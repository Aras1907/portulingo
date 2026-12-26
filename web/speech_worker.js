// Speech recognition off the page's main thread: Whisper base (int8) through sherpa-onnx WebAssembly.
const MODEL = 'https://huggingface.co/csukuangfj/sherpa-onnx-whisper-base/resolve/bb53ee204431c90d314c1cc08d28d23e5b7927cc/';
const ENGINE = 'assets/packages/sherpa_onnx_web/assets/';
const FILES = [
  ['base-encoder.int8.onnx', 29120534, '0b8fb1304b6109976038efff5ace81720e00386f3ff6b54ee8c75291ca0a1e11'],
  ['base-decoder.int8.onnx', 130672026, '9759d217388a01b3a4c7c15533201067b48ae819c4daafc8624e64b9409dc02d'],
  ['base-tokens.txt', 816730, null],
];
const TOTAL = FILES.reduce((a, f) => a + f[1], 0);
let engine, recognizer;

// Returns the file's bytes, from the browser cache when it is there.
async function file([name, size, sha], done) {
  const cache = await caches.open('portulingo-whisper-base-1');
  const hit = await cache.match(MODEL + name);
  if (hit) return new Uint8Array(await hit.arrayBuffer());
  const res = await fetch(MODEL + name);
  if (!res.ok) throw new Error('HTTP ' + res.status);
  const bytes = new Uint8Array(size);
  let at = 0, shown = -1;
  for (const reader = res.body.getReader(); ;) {
    const { value, done: end } = await reader.read();
    if (end) break;
    bytes.set(value, at); // throws if the file is longer than expected
    at += value.length;
    const pct = Math.floor(((done + at) * 100) / TOTAL);
    if (pct !== shown) postMessage({ progress: (shown = pct) });
  }
  const hex = sha && [...new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))].map((b) => b.toString(16).padStart(2, '0')).join('');
  if (at !== size || (sha && hex !== sha)) throw new Error('damaged download');
  await cache.put(MODEL + name, new Response(bytes));
  return bytes;
}

const config = (language) => ({
  modelConfig: {
    whisper: { encoder: FILES[0][0], decoder: FILES[1][0], language, task: 'transcribe' },
    tokens: FILES[2][0],
    numThreads: 1,
    debug: 0,
  },
});

async function load(keep) {
  let done = 0;
  for (const f of FILES) {
    const bytes = await file(f, done);
    done += f[1];
    if (keep) engine.FS_createDataFile('/', f[0], bytes, true, false, true);
  }
}

function run(samples) {
  const stream = recognizer.createStream();
  try {
    stream.acceptWaveform(16000, samples);
    recognizer.decode(stream);
    return recognizer.getResult(stream);
  } finally {
    stream.free();
  }
}

onmessage = async ({ data }) => {
  try {
    if (data.type === 'fetch') {
      await load(false);
      postMessage({ downloaded: true });
    } else if (data.type === 'load') {
      importScripts(ENGINE + 'sherpa-onnx-wasm-web.js', ENGINE + 'sherpa-onnx-asr.js');
      engine = await SherpaOnnx({ locateFile: (path) => ENGINE + path });
      await load(true);
      recognizer = new OfflineRecognizer(config(''), engine);
      postMessage({ ready: true });
    } else {
      let result = run(data.samples);
      const lang = (result.lang || '').replace(/[<>|]/g, '');
      // Listen again as Portuguese only if Whisper named another language.
      if (lang !== 'pt') {
        recognizer.setConfig(config('pt'));
        result = run(data.samples);
        recognizer.setConfig(config(''));
      }
      postMessage({ text: result.text.trim(), lang });
    }
  } catch (e) {
    postMessage({ error: String(e) });
  }
};
