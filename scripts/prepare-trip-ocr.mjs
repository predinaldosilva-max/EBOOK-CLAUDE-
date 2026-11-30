import { copyFile, mkdir } from 'node:fs/promises';

const files = {
  'tesseract.min.js': 'tesseract.js/dist/tesseract.min.js',
  'tesseract.min.js.LICENSE.txt': 'tesseract.js/dist/tesseract.min.js.LICENSE.txt',
  'worker.min.js': 'tesseract.js/dist/worker.min.js',
  'worker.min.js.LICENSE.txt': 'tesseract.js/dist/worker.min.js.LICENSE.txt',
  'tesseract-core-lstm.wasm.js': 'tesseract.js-core/tesseract-core-lstm.wasm.js',
  'tesseract.LICENSE': 'tesseract.js/LICENSE.md',
  'core.LICENSE': 'tesseract.js-core/LICENSE',
  'eng.traineddata.gz': '@tesseract.js-data/eng/4.0.0_best_int/eng.traineddata.gz',
};
const output = new URL('../usa-work-kit/js/vendor/trip-ocr/', import.meta.url);
await mkdir(output, { recursive: true });
await Promise.all(Object.entries(files).map(([name, source]) =>
  copyFile(new URL('../node_modules/' + source, import.meta.url), new URL(name, output))));
