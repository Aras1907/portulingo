// Speech recognition off the page's main thread: Kroko's Portuguese model through sherpa-onnx WebAssembly.
const MODEL = 'https://huggingface.co/kouhxp/sherpa-onnx-streaming-zipformer-pt-kroko/resolve/d0472d0660a2f6040132e42da37d6906368bcbb7/';
const ENGINE = 'assets/packages/sherpa_onnx_web/assets/';
const CACHE = 'portulingo-speech-pt-1';
const FILES = [
  ['encoder.onnx', 154878660, '336b9a62fd37d8b94855fcbe0414000aa5f1bd75d4cb907e112bd6b7ef97c52e'],
  ['decoder.onnx', 617488, '2380832dbb1867779a550aea3948776d6a53ffa1cccd075bb7592ebaf21b7638'],
  ['joiner.onnx', 336817, 'de7afbc23e7e55af7fed85780690b8f883c62b881fe14d546d9677151581962f'],
  ['tokens.txt', 6239, 'ff7e774b59714285d211a524223885fd9884cb878af97635d10042f56dbc56cd'],
];
const TOTAL = FILES.reduce((a, f) => a + f[1], 0);
let engine, recognizer, filter;

// Returns the file's bytes, from the browser cache when it is there.
async function file([name, size, sha], done) {
  const cache = await caches.open(CACHE);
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

const config = {
  featConfig: { sampleRate: 16000, featureDim: 80 },
  modelConfig: {
    transducer: { encoder: './encoder.onnx', decoder: './decoder.onnx', joiner: './joiner.onnx' },
    tokens: './tokens.txt',
    numThreads: 1,
    provider: 'cpu',
    debug: 0,
  },
  decodingMethod: 'greedy_search',
  maxActivePaths: 4,
  enableEndpoint: 0,
};

async function load(keep) {
  caches.delete('portulingo-whisper-base-1'); // the model of versions before 2.8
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
    stream.inputFinished();
    while (recognizer.isReady(stream)) recognizer.decode(stream);
    return recognizer.getResult(stream).text;
  } finally {
    stream.free();
  }
}

// Removes background noise. The filter (10 MB) ships with the app and loads when it is first needed.
async function clean(samples) {
  if (!filter) {
    const res = await fetch('assets/assets/noise/dpdfnet2.onnx');
    if (!res.ok) throw new Error('HTTP ' + res.status);
    engine.FS_createDataFile('/', 'dpdfnet2.onnx', new Uint8Array(await res.arrayBuffer()), true, false, true);
    importScripts(ENGINE + 'sherpa-onnx-speech-enhancement.js');
    filter = createOfflineSpeechDenoiser(engine, { model: { dpdfnet: { model: './dpdfnet2.onnx' }, numThreads: 1, debug: 0 } });
  }
  return filter.run(samples, 16000).samples;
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
      recognizer = createOnlineRecognizer(engine, config);
      postMessage({ ready: true });
    } else if (data.type === 'clean') {
      postMessage({ clean: await clean(data.samples) });
    } else {
      postMessage({ text: run(data.samples).trim() });
    }
  } catch (e) {
    postMessage({ error: String(e) });
  }
};
