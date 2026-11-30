import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import { once } from 'node:events';
import { readFile } from 'node:fs/promises';
import { resolve, extname } from 'node:path';
import { chromium, webkit, devices } from 'playwright';
import worker, { digest } from '../server/worker.mjs';
import { DB } from './helpers/license-db.mjs';

const directory = resolve('usa-work-kit');
const mime = {
  '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.png': 'image/png',
  '.webmanifest': 'application/manifest+json', '.gz': 'application/octet-stream',
};
const db = new DB();
const fixtureLicense = 'UW-0123456789ABCDEF';
await db.prepare('INSERT INTO licenses (id,password_hash,is_test) VALUES (?,?,1)')
  .bind('trip-fixture', await digest(fixtureLicense)).run();

const matrices = [
  ['DoorDash', 'DoorDash\n$24.00 guaranteed\nTotal 8 mi\nTotal 35 min\n2 deliveries', '24'],
  ['Instacart', 'Instacart\n$42.00\n8 mi\n35 min\n18 items (26 units)\n2 stores\n2 orders', '42'],
  ['Uber', 'UberX Exclusive\n$29.21\n12 min (4.9 mi)\n12 mins (5.1 mi)', '29.21'],
  ['Uber Eats', 'Uber Eats\n$17.00\nTotal 5.5 mi\nTotal 22 min\nDelivery (2)', '17'],
  ['Lyft', 'Lyft\n$24.03 incluido un bono de $4\n6 min · 2 mi\n16 min · 7.3 mi', '24.03'],
];

const server = createServer(async (req, res) => {
  try {
    const address = new URL(req.url, 'http://' + req.headers.host);
    if (address.pathname.startsWith('/api/')) {
      const parts = [];
      for await (const part of req) parts.push(part);
      const request = new Request(address, { method: req.method, headers: req.headers, body: Buffer.concat(parts) });
      const result = await worker.fetch(request, { DB: db, RATE_SECRET: 'trip-qa-unit-test-secret', ADMIN_TOKEN: 'trip-qa-fake-admin-token' });
      res.writeHead(result.status, Object.fromEntries(result.headers));
      res.end(Buffer.from(await result.arrayBuffer()));
      return;
    }
    if (req.method !== 'GET') {
      res.writeHead(405).end();
      return;
    }
    const path = resolve(directory, '.' + (address.pathname === '/' ? '/index.html' : address.pathname));
    if (!path.startsWith(directory + '/')) {
      res.writeHead(404).end();
      return;
    }
    res.setHeader('Content-Type', mime[extname(path)] || 'application/octet-stream');
    res.end(await readFile(path));
  } catch { res.writeHead(404).end(); }
});
server.listen(0, '127.0.0.1');
await once(server, 'listening');
const origin = 'http://127.0.0.1:' + server.address().port;

async function run(browser, device, includeShare) {
  const context = await browser.newContext(device);
  const page = await context.newPage();
  const errors = [];
  const external = [];
  if (process.env.UWK_OCR_DEBUG) page.on('console', m => console.log(m.text()));
  page.on('pageerror', error => errors.push(error.message));
  context.on('request', request => {
    if (!request.url().startsWith(origin + '/')) external.push(request.url());
  });
  try {
    await page.goto(origin);
    await page.locator('#accessPassword').waitFor();
    assert.equal(await page.locator('#trip-form').count(), 0);
    await page.locator('#accessPassword').fill(fixtureLicense);
    await page.locator('#accessForm button').click();
    await page.locator('#trip-form').waitFor();
    await page.locator('#permissionLater').click();
    assert.equal(await page.locator('.sidebar .nav button').count(), 2);
    const samples = await context.newPage();
    const images = [];
    for (const [platform, content, total] of matrices) {
      await samples.setContent('<body style="margin:0;background:white"><pre style="margin:0;padding:24px;color:black;background:white;font:25px/1.6 monospace"></pre>');
      await samples.locator('pre').evaluate((el, text) => { el.textContent = text; }, content);
      images.push({ name: 'offer.png', mimeType: 'image/png', buffer: await samples.locator('pre').screenshot() });
      if (process.env.UWK_OCR_DEBUG) await page.evaluate(() => {
        if (window.fixtureOCRWrapped) return;
        const read = TripCapture.read;
        TripCapture.read = async (...args) => { const result = await read(...args); console.log('Fixture OCR:', JSON.stringify(result)); return result; };
        window.fixtureOCRWrapped = true;
      });
      await page.locator('#trip-image').setInputFiles(images.at(-1));
      await page.waitForFunction(expected => document.querySelector('#trip-total').value === expected, total, { timeout: 45000 });
      assert.equal(await page.locator('[name=platform]').inputValue(), platform);
      assert.equal(await page.locator('.trip-verdict').textContent(), 'MAYBE');
      await page.locator('[name=verified]').check();
      assert.equal(await page.locator('.trip-verdict').textContent(), 'TAKE',
        JSON.stringify(await page.locator('#trip-form').evaluate(form => Object.fromEntries(new FormData(form)))));
      console.log('OCR + calculation:', platform);
    }
    await samples.close();
    await page.locator('#trip-settings summary').click();
    await page.locator('#profile-minHourly').fill('95');
    await page.locator('#trip-config button').click();
    assert.equal(await page.locator('.trip-verdict').textContent(), 'SKIP');
    await page.locator('[data-page=protection]').first().click();
    await page.locator('#createVault').waitFor();
    await page.locator('#createVault').click();
    await page.locator('.recovery-key').waitFor();
    const ownerBefore = await page.evaluate(() => Store.key());

    if (includeShare) {
      await page.evaluate(() => navigator.serviceWorker.ready.then(() => true));
      await page.waitForFunction(() => !!navigator.serviceWorker.controller);
      const data = [...images[0].buffer];
      await page.evaluate(bytes => {
        const form = document.createElement('form');
        form.action = '/trip-share';
        form.method = 'POST';
        form.enctype = 'multipart/form-data';
        const field = document.createElement('input');
        field.type = 'file';
        field.name = 'screenshot';
        const transfer = new DataTransfer();
        transfer.items.add(new File([new Uint8Array(bytes)], 'offer.png', { type: 'image/png' }));
        field.files = transfer.files;
        form.append(field);
        document.body.append(form);
        form.submit();
      }, data);
      await page.waitForFunction(() => document.querySelector('#trip-total')?.value === '24', undefined, { timeout: 45000 });
      assert.equal(await page.evaluate(async () => (await (await caches.open('uwk-trip-share-v1')).keys()).length), 0);
      console.log('Share target: browser intercepted upload locally, consumed and removed screenshot');
    } else {
      await page.locator('[data-page=home]').click();
    }
    assert.equal(await page.evaluate(() => Store.key()), ownerBefore);
    await page.locator('#trip-settings summary').click();
    assert.equal(await page.locator('#profile-minHourly').inputValue(), '95');
    assert.deepEqual(external, []);
    assert.deepEqual(errors, []);
    console.log('Activation, unchanged vault ownership, protection, local profiles and zero external requests passed');
  } finally { await context.close(); }
}

try {
  for (const [engine, device, share] of [[chromium, devices['Pixel 7'], true], [webkit, devices['iPhone 13'], false]]) {
    const options = engine === chromium && process.env.UWK_CHROMIUM
      ? { executablePath: process.env.UWK_CHROMIUM, args: ['--no-sandbox', '--disable-dev-shm-usage'] } : {};
    const browser = await engine.launch(options);
    try { await run(browser, device, share); } finally { await browser.close(); }
  }
} finally { server.close(); }
