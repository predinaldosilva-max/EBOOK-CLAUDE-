(function (root) {
  'use strict';
  const assets = new URL('./js/vendor/trip-ocr/', document.baseURI);
  const inbox = 'uwk-trip-share-v1';
  const imageTypes = ['image/png', 'image/jpeg', 'image/webp'];
  const maxBytes = 10 * 1024 * 1024;
  let loader, worker;
  let captureGeneration = 0;

  function loadOCR() {
    if (loader) return loader;
    loader = new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = new URL('tesseract.min.js', assets);
      script.onload = () => root.Tesseract?.createWorker ? resolve(root.Tesseract) : reject(Error('ocrUnavailable'));
      script.onerror = () => reject(Error('ocrUnavailable'));
      document.head.append(script);
    }).catch(err => { loader = null; throw err; });
    return loader;
  }

  function cancel() {
    captureGeneration++;
    const current = worker;
    worker = null;
    if (current) void current.terminate().catch(() => {});
  }

  async function read(image, progress) {
    if (!image || !imageTypes.includes(image.type) || image.size <= 0 || image.size > maxBytes) throw Error('imageInvalid');
    cancel();
    const generation = captureGeneration;
    let timeout;
    const active = () => {
      if (generation !== captureGeneration) throw Error('captureCanceled');
    };
    const recognize = async () => {
      const engine = await loadOCR();
      active();
      const current = await engine.createWorker('eng', 1, {
        workerPath: new URL('worker.min.js', assets).href,
        corePath: new URL('tesseract-core-lstm.wasm.js', assets).href,
        langPath: assets.href.slice(0, -1), workerBlobURL: false, cacheMethod: 'none',
        logger: message => {
          if (generation === captureGeneration && message.status === 'recognizing text') progress?.(message.progress);
        },
        errorHandler: () => {},
      });
      if (generation !== captureGeneration) {
        await current.terminate();
        active();
      }
      worker = current;
      await current.setParameters({ tessedit_pageseg_mode: '11', preserve_interword_spaces: '1' });
      active();
      const { data } = await current.recognize(image);
      active();
      return String(data.text || '').trim().slice(0, 12000);
    };
    try {
      return await Promise.race([
        recognize(),
        new Promise((_, reject) => { timeout = setTimeout(() => reject(Error('ocrTimeout')), 45000); }),
      ]);
    } finally {
      clearTimeout(timeout);
      if (generation === captureGeneration) cancel();
    }
  }

  async function shared() {
    const match = /^#trip-share=(?:([0-9a-f-]{36})\.([0-9a-f]{64})|unsupported)$/i.exec(location.hash);
    if (!match) return null;
    history.replaceState(history.state, '', location.pathname + location.search);
    if (!match[1] || !root.caches) throw Error('imageInvalid');
    const box = await caches.open(inbox);
    const key = new URL('./trip-inbox/' + match[1], document.baseURI);
    const response = await box.match(key);
    await box.delete(key);
    const stamped = Number(response?.headers.get('X-Captured-At'));
    if (!response || !stamped || Date.now() - stamped > 180000) throw Error('shareExpired');
    const unhex = value => Uint8Array.from(value.match(/../g) || [], pair => parseInt(pair, 16));
    const secret = await crypto.subtle.importKey('raw', unhex(match[2]), 'AES-GCM', false, ['decrypt']);
    const iv = unhex(response.headers.get('X-Image-IV') || '');
    const image = await crypto.subtle.decrypt({ name: 'AES-GCM', iv }, secret, await response.arrayBuffer());
    return new Blob([image], { type: response.headers.get('Content-Type') });

  }

  root.TripCapture = { read, cancel, shared };
})(window);
