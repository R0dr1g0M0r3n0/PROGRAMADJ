const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const test = require('node:test');

const root = join(__dirname, '../..');
const web = join(root, 'App/RestorationWeb');
const read = (path) => readFileSync(join(root, path), 'utf8');

test('the client sends typed low-pass parameters and returns native history', async () => {
  const { createRestorationBridge } = require(join(web, 'bridge.js'));
  const parameters = { cutoffHz: 2000, fftSize: 1024, overlap: 4 };
  const native = { version: 1, steps: [], pending: { lowPass: { settings: parameters } } };
  const send = createRestorationBridge(async (json) => {
    assert.deepEqual(JSON.parse(json), { version: 1, action: 'previewLowPass', ...parameters });
    return JSON.stringify(native);
  });
  assert.deepEqual(await send('previewLowPass', parameters), native);
});

test('the client rejects unknown actions, invalid parameters and incompatible replies', async () => {
  const { createRestorationBridge } = require(join(web, 'bridge.js'));
  let calls = 0;
  const send = createRestorationBridge(async () => {
    calls += 1;
    return JSON.stringify({ version: 2 });
  });
  await assert.rejects(send('importFile'), /comando/i);
  await assert.rejects(send('previewLowPass', { cutoffHz: -1, fftSize: 1024, overlap: 4 }), /parámetros/i);
  await assert.rejects(send('state', { source: 'original' }), /parámetros/i);
  assert.equal(calls, 0);
  await assert.rejects(send('state'), /versión/i);
  assert.equal(calls, 1);
});

test('the app bundles a local React shell and limits WebKit to the bundled main frame', () => {
  const html = read('App/RestorationWeb/index.html');
  const cmake = read('CMakeLists.txt');
  for (const name of ['index.html', 'studio.css', 'bridge.js', 'restoration.js',
    'react.production.min.js', 'react-dom.production.min.js', 'REACT-LICENSE.txt']) {
    assert.ok(cmake.includes(`App/RestorationWeb/${name}`), name);
    assert.ok(read(`App/RestorationWeb/${name}`).length > 0, name);
  }
  assert.match(html, /connect-src 'none'/);
  assert.match(html, /frame-src 'none'/);
  assert.match(html, /media-src 'none'/);
  assert.doesNotMatch(html, /(?:src|href)="https?:/);
  assert.match(read('App/AudioForgeApp.swift'), /RestorationWebHost\(workspace: \$workspace\)/);
  const host = read('App/RestorationWebHost.swift');
  assert.match(host, /frameInfo\.isMainFrame/);
  assert.match(host, /loadFileURL\(entry, allowingReadAccessTo: entry\.deletingLastPathComponent\(\)\)/);
  assert.match(host, /WKWebsiteDataStore\.nonPersistent\(\)/);
  const shell = read('App/RestorationWeb/restoration.js');
  for (const region of ['topbar', 'workspace-tabs', 'activity-bar', 'overview', 'channel-plot', 'inspector', 'transport']) {
    assert.ok(shell.includes(region), region);
  }
  for (const region of ['rx-bottom', 'rx-meters', 'rx-selection-table', 'rx-color-scale', 'db-axis', 'selection-overlay']) {
    assert.ok(shell.includes(region), region);
  }
  assert.match(shell, /ReactDOM\.createRoot/);
});

test('spectral requests transport the full native complex frame geometry and samples', async () => {
  const { createRestorationBridge, decodeRestorationSpectrum } = require(join(web, 'bridge.js'));
  const fftSize = 16, hopSize = 4, sourceFrameCount = 4, frameCount = 4;
  const encode = (channel) => {
    const bytes = Buffer.alloc(frameCount * (fftSize / 2 + 1) * 8);
    bytes.writeFloatLE(-1.25 - channel, 0);
    bytes.writeFloatLE(0.5, 4);
    bytes.writeFloatLE(-0, bytes.length - 4);
    return bytes.toString('base64');
  };
  const spectrum = { sampleRate: 48000, fftSize, hopSize, sourceFrameCount, frameCount,
    firstFrameStart: -12, waveform: [0.25, 0.5, 0.25], channels: [encode(0), encode(1)] };
  const send = createRestorationBridge(async (request) => {
    assert.deepEqual(JSON.parse(request), { version: 1, action: 'spectrum' });
    return JSON.stringify({ version: 1, spectrumRevision: 2, spectrum });
  });
  const reply = await send('spectrum');
  assert.equal(reply.spectrumRevision, 2);
  const decoded = decodeRestorationSpectrum(reply.spectrum);
  assert.equal(decoded.binCount, 9);
  assert.equal(decoded.frameCount, 4);
  assert.equal(decoded.firstFrameStart, -12);
  assert.equal(decoded.channels[0][0], -1.25);
  assert.equal(decoded.channels[1][0], -2.25);
  assert.equal(decoded.channels[0][1], 0.5);
  assert.ok(Object.is(decoded.channels[1].at(-1), -0));
  assert.throws(() => decodeRestorationSpectrum({ ...spectrum, channels: [encode(0), 'AAAA'] }), /STFT/);
  assert.throws(() => decodeRestorationSpectrum({ ...spectrum, frameCount: 3 }), /STFT/);
});

test('the spectrogram exposes wheel-controlled frequency zoom without replacing the native STFT', () => {
  const shell = read('App/RestorationWeb/restoration.js');
  assert.match(shell, /frequencyZoom/);
  assert.match(shell, /onWheel/);
  assert.match(shell, /preventDefault/);
  assert.match(shell, /Zoom freq/);
});

// Execute the real component handlers and renderer with deterministic hook/canvas seams.
// No production exports, DOM packages, network, or audio files are needed.
function frontendHarness(reply = () => Promise.resolve({})) {
  const vm = require('node:vm');
  let slots = [], cursor = 0, effects = [], requests = [];
  const React = {
    createElement: (type, props, ...children) => ({ type, props: props || {}, children: children.flat(Infinity) }),
    useState(initial) {
      const index = cursor++;
      if (!(index in slots)) slots[index] = initial;
      return [slots[index], (value) => { slots[index] = typeof value === 'function' ? value(slots[index]) : value; }];
    },
    useRef() {
      const index = cursor++;
      if (!(index in slots)) slots[index] = { current: null };
      return slots[index];
    },
    useEffect(effect, dependencies) {
      const index = cursor++, previous = slots[index];
      if (!previous || dependencies.some((value, i) => value !== previous.dependencies[i])) {
        effects.push(() => { previous?.cleanup?.(); slots[index] = { dependencies, cleanup: effect() }; });
      }
    },
  };
  const context = vm.createContext({ React, Uint8ClampedArray, window: {},
    createRestorationBridge: () => (...args) => { requests.push(args); return reply(...args); },
    decodeRestorationSpectrum: (spectrum) => spectrum });
  const source = read('App/RestorationWeb/restoration.js').replace(
    "ReactDOM.createRoot(document.getElementById('root')).render(h(App));",
    'globalThis.subject = { Editor, Inspector, Plot, plotSpectrum, App };');
  vm.runInContext(source, context);
  return { subject: context.subject, requests,
    render(name, props) { cursor = 0; effects = []; return context.subject[name](props); },
    reset() { slots = []; }, effects: () => effects,
  };
}
function nodes(tree, predicate) {
  if (!tree || typeof tree !== 'object') return [];
  return [...(predicate(tree) ? [tree] : []), ...tree.children.flatMap((child) => nodes(child, predicate))];
}
const byClass = (tree, name) => nodes(tree, (node) => node.props.className === name);
const textOf = (tree) => typeof tree === 'object' && tree ? tree.children.map(textOf).join(' ') : String(tree ?? '');
function spectrumFixture(fftSize = 1024) {
  const binCount = fftSize / 2 + 1, frameCount = 2;
  const channels = [new Float32Array(frameCount * binCount * 2), new Float32Array(frameCount * binCount * 2)];
  channels[0][2] = 1; channels[1][4] = 1;
  return { sampleRate: 48000, fftSize, binCount, frameCount, hopSize: fftSize / 4,
    firstFrameStart: -fftSize / 2, channels, waveform: [0, 0.1] };
}
function editorHarness(spectrum = spectrumFixture()) {
  const harness = frontendHarness();
  const render = () => harness.render('Editor', { analysis: { spectrum } });
  const zoom = () => byClass(render(), 'zoom-readout').map(textOf).join('');
  const wheel = (deltaY, deltaMode = 0, extra = {}) => {
    let prevented = false;
    byClass(render(), 'channel-canvas')[0].props.onWheel({ deltaY, deltaMode,
      currentTarget: { clientHeight: 400 }, preventDefault() { prevented = true; }, ...extra });
    return prevented;
  };
  return { ...harness, render, zoom, wheel };
}

test('wheel normalizes pixel/line/page units, ignores invalid values and stays finite at bounds', () => {
  const results = [[-100, 0], [-6.25, 1], [-0.25, 2]].map(([delta, mode]) => {
    const editor = editorHarness(); assert.equal(editor.wheel(delta, mode), true); return editor.zoom();
  });
  assert.equal(results[0], results[1]); assert.equal(results[1], results[2]);
  const editor = editorHarness();
  for (const delta of [NaN, Infinity, -Infinity]) { editor.wheel(delta); assert.match(editor.zoom(), /1\.00×/); }
  editor.wheel(-100, 9); assert.match(editor.zoom(), /1\.00×/);
  editor.wheel(-100, 0, { ctrlKey: true }); assert.match(editor.zoom(), /1\.00×/);
  editor.wheel(-Number.MAX_VALUE); assert.match(editor.zoom(), /8\.00×/);
  editor.wheel(Number.MAX_VALUE); assert.match(editor.zoom(), /1\.00×/);
  editor.wheel(-100); assert.match(editor.zoom(), /1\.12×/);
  editor.wheel(100); assert.match(editor.zoom(), /1\.00×/);
});

test('keyboard and named zoom/reset buttons operate without audio dispatch or byte mutation', () => {
  const spectrum = spectrumFixture();
  const before = spectrum.channels.map((values) => Buffer.from(values.buffer).toString('hex'));
  const editor = editorHarness(spectrum);
  const region = byClass(editor.render(), 'channel-canvas')[0];
  assert.equal(region.props.tabIndex, 0);
  assert.ok(region.props['aria-label']);
  const key = (key) => byClass(editor.render(), 'channel-canvas')[0].props.onKeyDown({ key, preventDefault() {} });
  key('+'); assert.match(editor.zoom(), /1\.12×/);
  key('-'); assert.match(editor.zoom(), /1\.00×/);
  key('='); key('0'); assert.match(editor.zoom(), /1\.00×/);
  for (const [label, expected] of [['Ampliar frecuencia', /1\.12×/], ['Reducir frecuencia', /1\.00×/],
    ['Ampliar frecuencia', /1\.12×/], ['Restablecer zoom', /1\.00×/]]) {
    const button = nodes(editor.render(), (node) => node.type === 'button' && node.props['aria-label'] === label)[0];
    assert.ok(button, label); button.props.onClick(); assert.match(editor.zoom(), expected);
  }
  assert.equal(editor.requests.length, 0);
  assert.deepEqual(spectrum.channels.map((values) => Buffer.from(values.buffer).toString('hex')), before);
});

test('axis and canvas use the actual rounded bins, including small FFTs', () => {
  for (const fftSize of [16, 1024]) {
    const spectrum = spectrumFixture(fftSize), editor = editorHarness(spectrum);
    editor.wheel(-Number.MAX_VALUE);
    const tree = editor.render();
    const expectedBins = Math.min(spectrum.binCount, Math.max(2, Math.round(spectrum.binCount / 8)));
    const expectedHz = (expectedBins - 1) * spectrum.sampleRate / fftSize;
    const axis = textOf(byClass(tree, 'frequency')[0]);
    assert.ok(axis.includes((expectedHz / 1000).toFixed(2)), axis);
    assert.ok(editor.zoom().includes((expectedHz / 1000).toFixed(2)), editor.zoom());
    const plot = editor.subject.Plot({ spectrum, channel: 0, className: 'channel-plot', frequencyZoom: 8 });
    assert.equal(plot.props.height, expectedBins);
    let image;
    editor.subject.plotSpectrum({ getContext: () => ({ createImageData: (width, height) =>
      ({ width, height, data: new Uint8ClampedArray(width * height * 4) }), putImageData: (value) => { image = value; } }) }, spectrum, 0, 8);
    assert.equal(image.height, plot.props.height);
  }
});

test('renderer preserves native complex bytes and distinct L/R pixels at every zoom', () => {
  const { subject } = frontendHarness(), spectrum = spectrumFixture();
  const before = spectrum.channels.map((values) => Buffer.from(values.buffer).toString('hex'));
  const draw = (channel, zoom) => {
    let image;
    subject.plotSpectrum({ getContext: () => ({ createImageData: (width, height) =>
      ({ width, height, data: new Uint8ClampedArray(width * height * 4) }), putImageData: (value) => { image = value; } }) }, spectrum, channel, zoom);
    return image;
  };
  for (const zoom of [1, 1.12, 8]) {
    const left = draw(0, zoom), right = draw(1, zoom);
    assert.notDeepEqual(left.data, right.data);
    const pixel = (image, bin) => [...image.data.slice(4 * ((image.height - 1 - bin) * image.width), 4 * ((image.height - 1 - bin) * image.width) + 3)];
    assert.deepEqual(pixel(left, 1), [255, 225, 150]);
    assert.deepEqual(pixel(right, 1), [8, 14, 28]);
  }
  assert.deepEqual(spectrum.channels.map((values) => Buffer.from(values.buffer).toString('hex')), before);
});

test('spectral UI truthfully describes relative scale and omits unimplemented controls', () => {
  const editor = editorHarness(), tree = editor.render();
  assert.match(textOf(tree), /84.*pico.*canal/i);
  assert.doesNotMatch(textOf(tree), /dBFS|De-click|Instant process/);
  const inspector = editor.subject.Inspector({ snapshot: {}, sendCommand() {}, searchRef: {}, busy: false });
  assert.equal(nodes(inspector, (node) => /Bypass/.test(node.props['aria-label'] || '')).length, 0);
});


test('wheel listener cancels native scrolling non-passively and cleans up', () => {
  const editor = editorHarness(), tree = editor.render();
  let listener, removed;
  tree.props.ref.current = { querySelectorAll: () => [{
    addEventListener(type, callback, options) { assert.equal(type, 'wheel'); assert.equal(options.passive, false); listener = callback; },
    removeEventListener(type, callback) { removed = callback; },
  }] };
  editor.effects().forEach((effect) => effect());
  let prevented = 0;
  listener({ deltaY: -100, deltaMode: 0, preventDefault: () => prevented++ });
  listener({ deltaY: NaN, deltaMode: 0, preventDefault: () => prevented++ });
  listener({ deltaY: 100, deltaMode: 0, ctrlKey: true, preventDefault: () => prevented++ });
  assert.equal(prevented, 1);
  // Explicitly exercise cleanup on a fresh isolated effect to avoid fake DOM lifecycle assumptions.
  const isolated = frontendHarness();
  const root = isolated.render('Editor', { analysis: { spectrum: spectrumFixture() } });
  root.props.ref.current = tree.props.ref.current;
  isolated.effects().forEach((effect) => effect());
  const currentListener = listener;
  isolated.render('Editor', { analysis: { spectrum: spectrumFixture() } });
  isolated.effects().forEach((effect) => effect());
  assert.equal(removed, currentListener);
});

test('native spectrum errors surface and obsolete revision replies cannot replace current analysis', async () => {
  const pending = [];
  const harness = frontendHarness((action) => new Promise((resolve) => pending.push({ action, resolve })));
  const render = () => harness.render('App', {});
  const flush = () => harness.effects().forEach((effect) => effect());
  const tick = () => new Promise((resolve) => setImmediate(resolve));
  const inspector = (tree) => nodes(tree, (node) => node.type === harness.subject.Inspector)[0];
  const editor = (tree) => nodes(tree, (node) => node.type === harness.subject.Editor)[0];
  render(); flush();
  assert.equal(pending[0].action, 'state');
  pending[0].resolve({ spectrumRevision: 1 }); await tick();
  let tree = render(); flush();
  assert.equal(pending[1].action, 'spectrum');
  const switching = inspector(tree).props.sendCommand('setSource', { source: 'processed' });
  pending[2].resolve({ spectrumRevision: 2 }); await switching;
  tree = render(); flush();
  pending[1].resolve({ spectrumRevision: 1, spectrum: { obsolete: true } }); await tick();
  assert.equal(editor(render()).props.analysis, null);
  pending[3].resolve({ spectrumRevision: 2, spectrumError: 'Native STFT failed' }); await tick();
  assert.equal(editor(render()).props.analysis.error, 'Native STFT failed');
  const retry = inspector(render()).props.sendCommand('setSource', { source: 'original' });
  pending[4].resolve({ spectrumRevision: 3 }); await retry;
  render(); flush();
  pending[5].resolve({ spectrumRevision: 2, spectrum: { wrongRevision: true } }); await tick();
  assert.equal(editor(render()).props.analysis, null);
});

test('responsive rules preserve all six editor rows and allow short-window scrolling', () => {
  const css = read('App/RestorationWeb/studio.css');
  assert.match(css, /grid-template-rows: auto 2\.4rem 1\.8rem minmax\(15rem, 1fr\) auto 2\.4rem/);
  assert.match(css, /max-height: 620px/);
  assert.match(css, /#root \{ overflow-y: auto; \}/);
  assert.match(css, /channel-canvas:focus-visible/);
  assert.doesNotMatch(css, /filter: saturate/);
});

test('import intent is parameterless and cannot smuggle web file paths', async () => {
  const { createRestorationBridge } = require(join(web, 'bridge.js'));
  let calls = 0;
  const send = createRestorationBridge(async (json) => {
    calls++; assert.deepEqual(JSON.parse(json), { version: 1, action: 'importAudio' });
    return JSON.stringify({ version: 1, fileName: 'fixture.flac' });
  });
  await assert.rejects(send('importAudio', { path: '/not-authorized.flac' }), /parámetros/);
  assert.equal((await send('importAudio')).fileName, 'fixture.flac'); assert.equal(calls, 1);
});

test('channel waveform decoder keeps separate envelopes and rejects malformed channels', () => {
  const { decodeRestorationSpectrum } = require(join(web, 'bridge.js'));
  const payload = { sampleRate: 48000, fftSize: 16, hopSize: 4, sourceFrameCount: 4,
    frameCount: 4, firstFrameStart: -12, waveform: [0.5, 0.8], channelWaveforms: [[0.5, 0.1], [0.2, 0.8]],
    channels: [Buffer.alloc(4 * 9 * 8).toString('base64'), Buffer.alloc(4 * 9 * 8).toString('base64')] };
  assert.deepEqual(decodeRestorationSpectrum(payload).channelWaveforms, payload.channelWaveforms);
  for (const channelWaveforms of [[[NaN, 0], [0, 0]], [[1]], [[0, 0], [-1, 0]]]) {
    assert.throws(() => decodeRestorationSpectrum({ ...payload, channelWaveforms }), /STFT/);
  }
});

test('native channel overlays differ, can be hidden and leave zoom intact', () => {
  const spectrum = spectrumFixture(); spectrum.channelWaveforms = [[0.8, 0.1], [0.1, 0.4]];
  const editor = editorHarness(spectrum), tree = editor.render();
  const overlays = nodes(tree, (node) => node.props.overlay === true);
  assert.equal(overlays.length, 2);
  const shapes = overlays.map((node) => node.type(node.props));
  assert.notEqual(textOf(shapes[0]), undefined);
  assert.notDeepEqual(nodes(shapes[0], (node) => node.type === 'polygon')[0].props.points,
    nodes(shapes[1], (node) => node.type === 'polygon')[0].props.points);
  const toggle = nodes(tree, (node) => node.type === 'button' && node.props['aria-label'] === 'Mostrar forma de onda')[0];
  assert.equal(toggle.props['aria-pressed'], true); toggle.props.onClick();
  assert.equal(nodes(editor.render(), (node) => node.props.overlay === true).length, 0);
  editor.wheel(-100); assert.match(editor.zoom(), /1.12×/);
  assert.equal(editor.requests.length, 0);
});
