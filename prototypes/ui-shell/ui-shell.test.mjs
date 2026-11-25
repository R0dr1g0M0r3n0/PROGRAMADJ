import assert from 'node:assert/strict';
import { existsSync, readFileSync } from 'node:fs';
import test from 'node:test';
import { runInNewContext } from 'node:vm';

function fixture(name) {
  const path = new URL(name, import.meta.url);
  return existsSync(path) ? readFileSync(path, 'utf8') : '';
}

const html = fixture('index.html');
const sandbox = {};
runInNewContext(fixture('model.js'), sandbox);
const model = sandbox.CrossMusicDemo ?? {};
const plain = (value) => JSON.parse(JSON.stringify(value));

test('all visible shell and editor copy is localized to professional Spanish', () => {
  const app = fixture('app.js');
  const sourceCheck = fixture('source-check.react.js');
  assert.match(html, /<html lang="es">/);
  for (const label of [
    'Saltar al área de trabajo', 'Colección y edición', 'Barra de actividades',
    'Explorador', 'Panel de inspección', 'Controles de disposición del espacio de trabajo',
    'EDITORES ABIERTOS', 'BIBLIOTECA MUSICAL', 'CARPETA ACTUAL',
    'Comprobación de origen', 'Restauración', 'Ajuste de tempo',
    'Edición de Hot Cues / cuadrícula', 'Etiquetas', 'Reproduciendo ahora',
    'Prototipo sin conexión', 'Biblioteca',
  ]) assert.ok(html.includes(label), `Expected shell label ${label} to be in Spanish`);
  for (const label of [
    'Reproducir', 'Pausar', 'Forma de onda', 'Buscar pistas', 'Todos los géneros',
    'Pista', 'Duración', 'Restablecer diseño', 'Guardar etiquetas',
    'No se encontraron pistas', 'Carpeta actual', 'ARCHIVO SELECCIONADO',
  ]) assert.ok(app.includes(label), `Expected editor label ${label} to be in Spanish`);
  for (const label of [
    'Espectrograma de frecuencias', 'ARCHIVO DE ORIGEN', 'Códec actual',
    'Profundidad de bits', 'Frecuencia de muestreo', 'Canales', 'Estéreo',
    'Posible procedencia con pérdida', 'Reproducir demostración sintética',
    'Silenciar demostración sintética', 'Volumen',
  ]) assert.ok(sourceCheck.includes(label), `Expected Source Check label ${label} to be in Spanish`);
  for (const technical of ['WAV', 'BPM', 'MP3', 'FLAC', 'MIDI', 'Spek']) {
    assert.ok(`${html}\n${app}\n${sourceCheck}`.includes(technical), `Expected ${technical} to remain unchanged`);
  }
  assert.match(html, /data-workspace/);
  assert.match(app, /condition:\s*'Healthy'/,
    'Expected internal quality states to remain unchanged');
});

test('specialist workspaces and dynamic feedback use Spanish UI copy', () => {
  const app = fixture('app.js');
  const sourceCheck = fixture('source-check.react.js');
  const ui = `${html}\n${app}\n${sourceCheck}`;
  for (const phrase of [
    'Reset anchor', 'Ableton-style clip view', 'Clip Detail and warp map',
    'Sample waveform', 'Sample controls', 'Undo edit', 'Reset samples',
    'Original fixture loaded.', 'Version readings', 'Spectrum profile',
    'does not repair or render audio', 'Illustrative modules only',
    'Beat grid on', 'Nudge selected +1 tick', 'Warp map status',
    'Authoritative mapping', 'Final version metadata', 'Selected final version',
    'Editing Candidate A', 'Complete every metadata field before saving.',
    'Workspace layout controls are ready.', 'Docked left',
    'synthetic source', 'No audio is played',
  ]) assert.ok(!ui.includes(phrase), `Unexpected untranslated UI copy: ${phrase}`);
  for (const phrase of [
    'Restablecer ancla', 'Forma de onda de muestra', 'Controles de muestra',
    'Deshacer edición', 'Restablecer muestras', 'Lecturas de versiones',
    'Perfil de espectro', 'No conecta iZotope ni procesa audio',
    'Cuadrícula rítmica activada', 'Mapa de tempo', 'Versión final',
    'Completa todos los campos de metadatos antes de guardar.',
  ]) assert.ok(ui.includes(phrase), `Expected localized specialist copy: ${phrase}`);
});

test('workspace headings, accessible names, and feedback are localized', () => {
  const expected = {
    restoration: ['>Restauración</h1>', 'Banco de restauración sintético'],
    warp: ['>Ajuste de tempo</h1>', 'Detalles del clip y mapa de tempo'],
    'hot-cues-grid': ['>Edición de Hot Cues / cuadrícula</h1>'],
    tags: ['>Etiquetas</h1>', 'Editando los metadatos de Candidata A'],
    'sample-repair': ['>Reparación de muestras</h1>'],
    analysis: ['>Análisis</h1>'],
  };
  for (const [route, phrases] of Object.entries(expected)) {
    const rendered = renderWorkspace(route).html;
    for (const phrase of phrases) assert.ok(rendered.includes(phrase), `${route}: ${phrase}`);
  }
  const app = fixture('app.js');
  for (const phrase of ['Cuadrícula rítmica desactivada', 'Etiquetas guardadas para', 'Anclaje ${zero(i + 1)}']) {
    assert.ok(app.includes(phrase), `Expected localized feedback: ${phrase}`);
  }
});

test('panel layout feedback uses readable Spanish names instead of internal identifiers', () => {
  const app = fixture('app.js');
  assert.doesNotMatch(app, /\? 'Expand' : 'Collapse'/);
  assert.doesNotMatch(app, /panelAction\.replace\('-'/);
  assert.match(app, /item\.getAttribute\('aria-label'\)/);
  assert.match(app, /'Expandir' : 'Contraer'/);
});

test('the local shell opens Source Check and links the five editor steps in order', () => {
  assert.match(html, /<title>Cross Music Editor<\/title>/, 'Expected the document title to identify the editor');
  const links = [...html.matchAll(/href="#([\w-]+)" data-workspace(?: aria-current="page")?>([^<]*(?:<[^>]+>[^<]*)*?)<\/a>/g)];
  assert.deepEqual(links.map((link) => link[1]), [
    'source-check', 'restoration', 'warp', 'hot-cues-grid', 'tags',
  ]);
  assert.match(html, /href="#source-check" data-workspace aria-current="page"/,
    'Expected Source Check to be the default workspace link');
  assert.match(html, /<main id="workspace" class="editor-canvas" tabindex="-1" aria-live="polite">/);
  assert.match(html, /demostración sintética/i);
});

test('the Source Check desktop mockup separates library, analysis, inspector, and transport regions', () => {
  const css = fixture('studio.css');
  assert.match(html, /<aside class="explorer-sidebar" aria-label="Explorador">/,
    'Expected the left rail to represent the local library');
  assert.match(html, /class="library-folder-list"[\s\S]*Night Transit\.wav/,
    'Expected a visible, synthetic folder and selected track in the library rail');
  assert.match(css, /\.ide-shell:has\(\.source-check-view\)\s*\{[^}]*grid-template-columns:\s*3rem 14rem minmax\(0, 1fr\)/,
    'Expected the local library rail and central canvas to fill the editor without the removed inspector');
  assert.match(css, /\.source-check-view\s*\{[^}]*grid-template-rows:/,
    'Expected the central Source Check analysis surface to retain its own workspace region');
  assert.match(css, /\.spectrogram-section\s*\{[^}]*grid-template-rows:/,
    'Expected the central source analysis panel to remain visually distinct');
  assert.match(css, /\.synthetic-player\s*\{[^}]*display:\s*none/,
    'Expected player controls to stay outside the minimal Spek canvas');
  assert.match(css, /\.source-preview-panel\s*\{[^}]*border-left:|\.source-preview-panel\s*\{[^}]*border:/,
    'Expected the selected-file preview to remain a distinct panel beside the table');
});

test('Source Check desktop rows, facts, and inspector have collision-safe sizing rules', () => {
  const css = fixture('studio.css');
  const rule = (selector) => {
    const escaped = selector.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    return css.match(new RegExp(`${escaped}\\s*\\{([^}]*)\\}`))?.[1] ?? '';
  };

  assert.match(rule('#source-file-table'), /table-layout:\s*fixed/,
    'Expected predictable file-table columns instead of intrinsic text collisions');
  assert.match(rule('.source-fact-strip'), /display:\s*grid/,
    'Expected source facts and the breadcrumb to occupy explicit non-overlapping tracks');
  assert.match(rule('.source-check-breadcrumb'), /min-width:\s*0/,
    'Expected long breadcrumb segments to be allowed to shrink');
  assert.match(rule('.source-file-list'), /display:\s*grid/,
    'Expected inspector file rows to stack without overlap');
  assert.match(rule('.source-file-row'), /grid-template-columns:\s*minmax\(0,\s*1fr\)\s+auto/,
    'Expected inspector names and status labels to use separate bounded columns');
  assert.match(rule('.source-file-evidence'), /grid-column:\s*1\s*\/\s*-1/,
    'Expected inspector evidence to wrap on its own row');
});

test('Source Check quality evidence wraps and the short-viewport layout is bounded', () => {
  const css = fixture('studio.css');
  const rule = (selector) => {
    const escaped = selector.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    return css.match(new RegExp(`${escaped}\\s*\\{([^}]*)\\}`))?.[1] ?? '';
  };

  assert.match(rule('.source-quality-fact'), /display:\s*grid/,
    'Expected quality label and evidence to occupy separate layout tracks');
  assert.match(rule('.source-quality-fact'), /grid-template-columns:\s*minmax\(0,\s*[^;]+\)\s+minmax\(0,\s*[^;]+\)/,
    'Expected quality and evidence tracks to shrink within their container');
  assert.match(rule('.source-quality-fact > *'), /min-width:\s*0/,
    'Expected long quality content to wrap rather than overlap adjacent content');
  assert.match(rule('.spectrogram-section'), /grid-template-rows:\s*auto\s+auto\s+minmax\(0,\s*1fr\)\s+auto/,
    'Expected explicit rows for heading, quality fact, spectrogram, and legend');
  assert.match(rule('.spectrogram-frame'), /grid-template-rows:\s*minmax\(0,\s*1fr\)\s+1\.2rem/,
    'Expected the spectrogram to shrink inside the viewport-bounded analysis row');
  assert.match(rule('.spectrogram'), /min-height:\s*0/,
    'Expected the SVG not to force the analysis row below a short viewport');
  assert.match(rule('.source-check-view'), /grid-template-rows:\s*auto\s+auto\s+minmax\(0,\s*1fr\)\s+auto/,
    'Expected the main analysis row to absorb available height without pushing the spectrogram down');
  assert.match(css, /@media \(min-width:\s*68\.01rem\)\s+and\s+\(max-height:\s*68rem\)[\s\S]*?\.source-check-view\s*\{\s*height:\s*clamp\(28rem,\s*calc\(100vh - 24\.5rem\),\s*62rem\);\s*\}/,
    'Expected short desktop viewports to compact the library and reserve viewport height for analysis');
});

test('the prototype loads only adjacent classic scripts and a local stylesheet', () => {
  const scripts = [...html.matchAll(/<script\b([^>]*)>/g)].map((match) => match[1]);
  assert.deepEqual(scripts, [
    ' defer src="model.js"',
    ' defer src="node_modules/react/umd/react.production.min.js"',
    ' defer src="node_modules/react-dom/umd/react-dom.production.min.js"',
    ' defer src="source-check.react.js"',
    ' defer src="app.js"',
  ], 'Expected ordered, local classic scripts and no runtime CDN');
  const targets = [...html.matchAll(/\b(?:src|href)="([^"]+)"/g)].map((match) => match[1]);
  assert.ok(targets.includes('studio.css'));
  assert.ok(targets.every((target) => /^#[a-z-]+$|^[\w./-]+\.(?:js|css)$/.test(target)));
});

test('transport seek clamps to the track and wraps only when the demo loop is active', () => {
  const { seek, advance } = model.transport ?? {};
  assert.equal(seek?.(323, 228), 228, 'Expected seeks past the end to stop at 228 seconds');
  assert.equal(seek(-1, 228), 0);
  assert.equal(advance(227, 2, 228, null), 228);
  assert.equal(advance(15.5, 1, 228, { start: 8, end: 16 }), 8.5);
  assert.equal(advance(2, 1, 228, { start: 8, end: 16 }), 3);
});

test('timeline zoom centers the playhead where possible and stays inside the track', () => {
  const view = model.transport?.visibleWindow;
  assert.deepEqual(plain(view?.(228, 100, 2) ?? null), { start: 43, end: 157 },
    'Expected 2× zoom to center on the playhead');
  assert.deepEqual(plain(view(228, 220, 4)), { start: 171, end: 228 });
});

test('search matches track and metadata without case sensitivity and supports no results', () => {
  const rows = [
    { title: 'Night Transit', artist: 'Mara Vale', key: '8A' },
    { title: 'Low Current', artist: 'Static Palm', key: '9A' },
  ];
  assert.deepEqual(plain(model.filterTracks?.(rows, '  PALM ') ?? []), [rows[1]],
    'Expected a case-insensitive match on artist metadata');
  assert.deepEqual(plain(model.filterTracks(rows, '13A')), []);
  assert.deepEqual(plain(model.filterTracks(rows, '')), rows);
});

test('sample pointer coordinates snap to a discrete index and signed integer value', () => {
  const pointAt = model.samples?.pointAt;
  assert.deepEqual(plain(pointAt?.(0.52, 0.255, 9) ?? null), { index: 4, value: 49 },
    'Expected mapped pointer input to select sample 4 and set +49');
  assert.deepEqual(plain(pointAt(2, -1, 9)), { index: 8, value: 100 });
  assert.deepEqual(plain(pointAt(-1, 2, 9)), { index: 0, value: -100 });
});

test('pencil strokes undo as one edit, canceled strokes are discarded, reset is undoable', () => {
  const edit = model.samples?.createEditor([0, 20, -20]);
  assert.ok(edit, 'Expected a reversible synthetic sample editor');
  edit.begin();
  edit.set(0, 115);
  edit.set(1, -11.4);
  edit.commit();
  assert.deepEqual(plain(edit.values), [100, -11, -20]);
  assert.equal(edit.undo(), true);
  assert.deepEqual(plain(edit.values), [0, 20, -20]);
  assert.equal(edit.undo(), false);
  edit.begin();
  edit.set(0, 55);
  edit.cancel();
  assert.equal(edit.canUndo, false);
  assert.deepEqual(plain(edit.values), [0, 20, -20]);
  edit.set(2, 12);
  edit.reset();
  assert.deepEqual(plain(edit.values), [0, 20, -20]);
  edit.undo();
  assert.deepEqual(plain(edit.values), [0, 20, 12]);
});

test('the Warp marker nudge respects adjacent anchors and supports exact reset', () => {
  const nudge = model.warp?.offset;
  assert.equal(nudge?.(10, 0, 18, 15), 4, 'Expected the offset to stop one tick before the next anchor');
  assert.equal(nudge(10, 0, -18, 5), -4);
  assert.equal(nudge(10, 0, 2, 15), 2);
});

test('the file preview ships the studio stylesheet and its visual interaction rules', () => {
  const css = fixture('studio.css');
  assert.ok(css.length, 'Expected the linked studio.css to exist beside index.html');
  assert.match(css, /:focus-visible\s*\{[^}]*outline:/, 'Keyboard focus needs a visible outline');
  assert.match(css, /\.grid-on \.grid-lines\s*\{[^}]*visibility:\s*visible/, 'Grid toggle must reveal beat lines');
  assert.match(css, /#sample-plot\s*\{[^}]*touch-action:\s*none/, 'Touch pencil must not scroll the plot during a stroke');
});

function paletteColor(css, name) {
  const hex = css.match(new RegExp(`--${name}:\\s*#([a-f\\d]{6})\\s*;`, 'i'))?.[1];
  assert.ok(hex, `Expected a hex color for --${name}`);
  return hex.match(/../g).map((channel) => parseInt(channel, 16));
}

function contrast(left, right) {
  const luminance = (rgb) => rgb.map((channel) => channel / 255)
    .map((value) => value <= 0.04045 ? value / 12.92 : ((value + 0.055) / 1.055) ** 2.4)
    .reduce((sum, value, index) => sum + value * [0.2126, 0.7152, 0.0722][index], 0);
  const [darker, lighter] = [luminance(left), luminance(right)].sort((a, b) => a - b);
  return (lighter + 0.05) / (darker + 0.05);
}

test('the shared brand, selection, and timeline overlays use the blue accent', () => {
  const css = fixture('studio.css');
  for (const name of ['accent', 'accent-bg', 'accent-hover', 'selection-line']) {
    const [red, green, blue] = paletteColor(css, name);
    assert.ok(blue > green && green > red, `Expected --${name} to be blue`);
  }
  assert.match(css, /\.logo\s*\{[^}]*stroke:\s*var\(--accent\)/);
  assert.match(css, /\.workspace-switcher a\[aria-current="page"\]\s*\{[^}]*background:\s*var\(--accent-bg\)[^}]*color:\s*var\(--accent\)/);
  assert.match(css, /\.loop-shade, #overview-window\s*\{[^}]*background:[^;]*var\(--accent\)/);
  assert.match(css, /\n#overview-window\s*\{[^}]*background:[^;]*var\(--accent\)/);
  assert.doesNotMatch(css, /#(?:0d241d|c4f8dd|6ef2c5(?:26|84|16|70))\b/i,
    'Expected no legacy green literals in the primary action or timeline selection');
});

test('accent text, primary actions and the keyboard focus outline retain contrast', () => {
  const css = fixture('studio.css');
  assert.match(css, /\.control\.primary\s*\{[^}]*color:\s*var\(--accent-ink\)[^}]*background:\s*var\(--accent\)/,
    'Expected primary actions to use paired accent and text colors');
  assert.match(css, /\.control\.primary:hover\s*\{[^}]*background:\s*var\(--accent-hover\)/);
  assert.match(css, /:focus-visible\s*\{[^}]*outline:\s*2px solid var\(--focus\)[^}]*outline-offset:\s*3px/);
  for (const [foreground, background, minimum] of [
    ['accent', 'accent-bg', 4.5],
    ['accent', 'control', 4.5],
    ['accent-ink', 'accent', 4.5],
    ['accent-ink', 'accent-hover', 4.5],
    ['selection-line', 'accent-bg', 3],
    ['focus', 'control', 3],
    ['focus', 'accent-bg', 3],
  ]) {
    const ratio = contrast(paletteColor(css, foreground), paletteColor(css, background));
    assert.ok(ratio >= minimum, `Expected --${foreground} on --${background} to reach ${minimum}:1, got ${ratio.toFixed(2)}:1`);
  }
});

test('waveforms, cue colors, and spectrum marks keep their signal palette', () => {
  const css = fixture('studio.css');
  for (const [index, band, color] of [[0, 'low', '#af67ee'], [1, 'mid', '#ff905f'], [2, 'high', '#60ebdd']]) {
    assert.match(css, new RegExp(`--${band}:\\s*${color};`));
    assert.match(css, new RegExp(`\\.wave-color \\.band-${index}\\s*\\{[^}]*stroke:\\s*var\\(--${band}\\)`));
    assert.match(css, new RegExp(`\\.band-key \\.${band}\\s*\\{[^}]*background:\\s*var\\(--${band}\\)`));
  }
  assert.match(css, /\.jade\s*\{[^}]*--tint:\s*#6ef2c5/);
  assert.match(css, /\.spectrum i\s*\{[^}]*border-top:\s*1px solid #91efd1;[^}]*background:\s*#438c7b/);
  assert.match(css, /--wave-edit:\s*#a7f0ca;/);
  assert.match(css, /\.restore-plot\.is-preview\s*\{[^}]*--tint:\s*var\(--wave-edit\)/);
  assert.match(css, /\.sample-line\s*\{[^}]*stroke:\s*var\(--wave-edit\)/);
  assert.match(css, /\.sample-dot\s*\{[^}]*stroke:\s*var\(--wave-edit\)/);
  assert.match(css, /\.sample-dot\.current\s*\{[^}]*stroke:\s*#ffcf76/);
});

test('a pencil stroke fills skipped sample indexes in either direction and undoes once', () => {
  const editor = model.samples.createEditor([0, 0, 0, 0, 0]);
  assert.equal(typeof editor.strokeTo, 'function', 'Expected a stroke operation that fills gaps between pointer events');
  editor.begin();
  editor.strokeTo(1, -30);
  editor.strokeTo(4, 30);
  assert.deepEqual(plain(editor.values), [0, -30, -10, 10, 30]);
  editor.strokeTo(2, -10);
  assert.deepEqual(plain(editor.values), [0, -30, -10, 10, 30]);
  editor.strokeTo(0, 10);
  editor.strokeTo(0, 20);
  editor.commit();
  assert.deepEqual(plain(editor.values), [20, 0, -10, 10, 30]);
  assert.equal(editor.undo(), true);
  assert.deepEqual(plain(editor.values), [0, 0, 0, 0, 0]);
  assert.equal(editor.canUndo, false);
});

test('a canceled stroke leaves no edits or anchor to connect to the next stroke', () => {
  const editor = model.samples.createEditor([0, 0, 0, 0]);
  assert.equal(typeof editor.strokeTo, 'function', 'Expected a reversible pencil stroke operation');
  editor.begin();
  editor.strokeTo(0, 40);
  editor.strokeTo(2, 60);
  editor.cancel();
  assert.deepEqual(plain(editor.values), [0, 0, 0, 0]);
  editor.strokeTo(0, 40);
  editor.begin();
  editor.strokeTo(3, -30);
  editor.commit();
  assert.deepEqual(plain(editor.values), [0, 0, 0, -30]);
});

function renderWorkspace(route) {
  const nodes = new Map();
  const sourceCheckUpdates = [];
  function node(selector) {
    if (!nodes.has(selector)) {
      const events = new Map();
      nodes.set(selector, {
        innerHTML: '', textContent: '',
        hidden: selector === '#fakin-library-view', attributes: {},
        classList: { toggle() {} },
        style: { properties: {}, setProperty(name, value) { this.properties[name] = value; } },
        setAttribute(name, value) { this.attributes[name] = value; },
        focus() {}, open: false,
        showModal() { this.open = true; },
        close() { this.open = false; events.get('close')?.(); },
        addEventListener: (type, handler) => events.set(type, handler),
        fire: (type, event) => events.get(type)?.(event),
        querySelector: node,
        querySelectorAll: () => [],
      });
    }
    return nodes.get(selector);
  }
  const location = { hash: route ? `#${route}` : '' };
  const windowEvents = new Map();
  runInNewContext(fixture('app.js'), {
    CrossMusicDemo: model,
    document: { querySelector: node, querySelectorAll: () => [] },
    location,
    window: {
      addEventListener: (type, handler) => windowEvents.set(type, handler), scrollTo() {},
      CrossMusicSourceCheck: { mount: (target, source) => {
        sourceCheckUpdates.push(source);
        return {
          update(nextSource) { sourceCheckUpdates.push(nextSource); },
          unmount() {},
        };
      } },
    },
    cancelAnimationFrame() {},
  });
  return {
    html: node('main').innerHTML,
    node,
    windowEvents,
    sourceCheckUpdates,
    go(next) {
      location.hash = `#${next}`;
      windowEvents.get('hashchange')?.();
      return node('main').innerHTML;
    },
  };
}

test('each workspace uses the shared header to identify its own collection, track, or source fixture', () => {
  const sources = {
    library: 'Sesión Night Transit',
    'dj-preparation': 'Night Transit',
    warp: 'Night Transit',
    'sample-repair': 'Impulso sintético',
    analysis: 'Comparación de másteres',
  };
  for (const [route, source] of Object.entries(sources)) {
    const { html: rendered } = renderWorkspace(route);
    const header = rendered.match(/<header class="page-head">[\s\S]*?<\/header>/)?.[0] ?? '';
    assert.match(header, new RegExp(`<h1 id="${route}" tabindex="-1">`));
    assert.match(header, /class="workspace-source"/, `Expected shared source identity in ${route}`);
    assert.match(header, new RegExp(`>${source}<`), `Expected the actual fixture in ${route}`);
  }
});

test('the Library provides a labelled playlist browser and a read-only listening order', () => {
  const { html: rendered, node } = renderWorkspace('library');
  assert.match(rendered, /role="group" aria-label="Listas de reproducción"/, 'Expected a labelled playlist browser');
  assert.match(rendered, /<button[^>]+data-playlist="all"[^>]+aria-pressed="true"/);
  assert.match(rendered, /<nav aria-label="Colección de la biblioteca">/, 'Expected dedicated Library collection navigation');
  assert.match(node('#listening-track').innerHTML, /Night Transit/);

  node('#playlist-filters').fire('click', {
    target: { closest: () => ({ dataset: { playlist: 'opening' } }) },
  });
  const rows = node('#track-rows').innerHTML;
  assert.match(rows, /Night Transit[\s\S]*Low Current[\s\S]*After the Signal/);
  assert.doesNotMatch(rows, /Glass Recall/);
  assert.match(node('#demo-queue').innerHTML, /Low Current[\s\S]*Glass Recall[\s\S]*After the Signal/);
  node('#queue-source').fire('click');
  const order = node('#demo-queue').innerHTML;
  assert.match(order, /<ol[\s\S]*Low Current[\s\S]*After the Signal[\s\S]*<\/ol>/);
  assert.doesNotMatch(order, /Glass Recall|<(?:button|a|audio)\b/);

  node('#track-rows').fire('click', {
    target: { closest: () => ({ dataset: { track: '1' } }) },
  });
  assert.match(node('#listening-track').innerHTML, /Low Current/);
  assert.match(node('#demo-queue').innerHTML, /After the Signal/);
  assert.doesNotMatch(node('#demo-queue').innerHTML, /Low Current/);
  assert.match(node('#listening-status').textContent, /Low Current.*1 pista.*Sesión de apertura/);
});

test('the browser visual language reuses source, row, state, and reflow styles', () => {
  const css = fixture('studio.css');
  assert.match(css, /\.workspace-source\s*\{[^}]*display:\s*flex/, 'Expected a shared source identity layout');
  assert.match(css, /\.track-choice\s*\{[^}]*display:\s*flex/, 'Track rows should align artwork and metadata side by side');
  assert.match(css, /\.playlist-choice\[aria-pressed="true"\]/, 'The selected playlist needs a visible state');
  assert.match(css, /@media\s*\(max-width:[^)]+\)\s*\{[\s\S]*?\.workspace-source\s*\{[^}]*flex-wrap:\s*wrap/,
    'Source identity has to reflow on narrow screens');
});

test('the collection uses a desktop shelf and listening column without changing reading order', () => {
  const css = fixture('studio.css');
  assert.match(html, /<main id="workspace"[\s\S]*?<\/main>\s*<\/div>\s*<\/section>\s*<aside id="inspector-panel"/);
  assert.match(css, /\.studio:has\(> \.listening-desk\[data-layout="expanded"\]\)\s*\{[^}]*grid-template-columns:\s*minmax\(0, 1fr\) minmax\(/);
  assert.match(css, /\.library-grid\s*\{[^}]*display:\s*grid[^}]*grid-template-columns:\s*minmax\([^)]*\) minmax\(0, 1fr\)/);
  assert.match(css, /\.album-sleeves\s*\{[^}]*grid-template-columns:\s*repeat\(auto-fit,/);
});

test('the narrow Library heading links to the focusable listening desk without rebuilding Library', () => {
  const { html: rendered, node, go } = renderWorkspace('library');
  const css = fixture('studio.css');
  const header = rendered.match(/<header class="page-head">[\s\S]*?<\/header>/)?.[0] ?? '';
  assert.match(header, /href="#listening-desk">Ir a Reproduciendo ahora<\/a>/, 'Expected the jump beside the Library heading');
  assert.match(html, /<aside id="listening-desk"[^>]*tabindex="-1"/);
  assert.equal([...html.matchAll(/id="listening-desk"/g)].length, 1);
  assert.match(css, /#playlist-filters\s*\{[^}]*grid-template-columns:\s*repeat\(3,\s*minmax\(0,\s*1fr\)\)/);
  assert.match(css, /\.playlist-choice\s*\{[^}]*min-height:\s*2\.75rem/);

  node('#track-search').value = 'palm';
  node('#track-search').fire('input');
  const rows = node('#track-rows').innerHTML;
  assert.match(rows, /Low Current/);
  assert.doesNotMatch(rows, /Night Transit/);
  node('main').innerHTML += '<!-- current Library instance -->';
  assert.match(go('listening-desk'), /current Library instance/);
  assert.equal(node('#track-rows').innerHTML, rows);
});

test('bare and unrecognized routes open Source Check and expose the shared demo disclaimer', () => {
  for (const route of ['', 'unknown']) {
    assert.match(renderWorkspace(route).html, /data-source-check-react-root/,
      'Expected unrecognized or empty hash to mount the Source Check screen');
  }
  assert.match(html, /<h2[^>]*>Reproduciendo ahora<\/h2>/);
  assert.match(html, /Demostración[^<]*sin reproducción de audio/i);
  assert.match(html, /id="listening-status" role="status"/);
  assert.doesNotMatch(html, /<audio\b/);
});

test('sleeve selection filters Library rows without changing the selected track or the queue', () => {
  const { node } = renderWorkspace('library');
  const initialQueue = node('#demo-queue').innerHTML;
  node('#album-filters').fire('click', {
    target: { closest: () => ({ dataset: { album: 'submerged' } }) },
  });
  const rows = node('#track-rows').innerHTML;
  assert.match(rows, /Low Current/, 'Expected album drill-down to display a track from that release');
  assert.doesNotMatch(rows, /Night Transit|Glass Recall/);
  assert.match(node('#listening-track').innerHTML, /Night Transit/);
  assert.equal(node('#demo-queue').innerHTML, initialQueue);
  node('#track-search').value = 'no match';
  node('#track-search').fire('input');
  assert.match(node('#track-rows').innerHTML, /No se encontraron pistas/);
  assert.equal(node('#demo-queue').innerHTML, initialQueue);
});

test('the shared queue keeps the chosen order and a separate selected track across workspace changes', () => {
  const { node, go } = renderWorkspace('library');
  assert.match(node('#demo-queue').innerHTML, /Low Current.*Glass Recall/s,
    'Expected the default demo queue to follow collection order');
  node('#playlist-filters').fire('click', {
    target: { closest: () => ({ dataset: { playlist: 'late' } }) },
  });
  node('#queue-source').fire('click');
  node('#track-rows').fire('click', {
    target: { closest: () => ({ dataset: { track: '2' } }) },
  });
  assert.match(node('#demo-queue').innerHTML, /Night Transit.*Silver Boundary/s);
  const order = node('#demo-queue').innerHTML;
  for (const route of ['dj-preparation', 'restoration', 'warp', 'sample-repair', 'analysis', 'library']) {
    go(route);
    assert.match(node('#listening-track').innerHTML, /Glass Recall/);
    assert.equal(node('#demo-queue').innerHTML, order);
  }
  assert.match(go('dj-preparation'), /class="source-identity"[\s\S]*?<strong>Glass Recall<\/strong>/);
});

test('Library leads with an offline track register whose waveform silhouettes follow the filtered tracks', () => {
  const { html: rendered, node } = renderWorkspace('library');
  assert.match(rendered, /class="panel library-panel"[\s\S]*class="album-shelf"/,
    'Expected the track register, not the release shelf, to lead Library');
  assert.match(rendered, /<th scope="col" class="track-profile">Forma de onda de demostración<\/th>/,
    'The synthetic silhouette must not imply measured audio data');
  const readProfiles = () => [...node('#track-rows').innerHTML.matchAll(
    /class="track-profile"><svg class="wave-svg wave-fingerprint"[^>]*aria-hidden="true"><path[^>]* d="([^"]+)"/g,
  )].map((match) => match[1]);
  const profiles = readProfiles();
  assert.equal(profiles.length, 5);
  assert.equal(new Set(profiles).size, 5, 'Every synthetic track has its own silhouette');
  node('#track-search').value = 'palm';
  node('#track-search').fire('input');
  assert.deepEqual(readProfiles(), [profiles[1]], 'Filtering retains the actual track’s silhouette');
});

test('editor steps compose dedicated views for their audio tasks', () => {
  const render = (route) => renderWorkspace(route).html;
  assert.match(render('source-check'), /data-source-check-react-root/);
  assert.match(render('restoration'), /class="panel rx-workbench"/);
  assert.match(render('warp'), /Vista de clips inspirada en Ableton[\s\S]*data-warp-map="shared"/);
  assert.match(render('hot-cues-grid'), /data-warp-map="shared"[\s\S]*mismos desplazamientos/);
  assert.match(render('tags'), /Versión final seleccionada[\s\S]*id="final-version"/);
});

test('the workspace exposes local data with tabular digits, scoped table overflow, and reduced motion', () => {
  const css = fixture('studio.css');
  assert.match(css, /font-variant-numeric:\s*tabular-nums/);
  assert.match(css, /\.table-wrap\s*\{[^}]*overflow-x:\s*auto/);
  assert.match(css, /@media\s*\(prefers-reduced-motion:\s*reduce\)[\s\S]*?transition:\s*none/);
  assert.match(html, /<meta name="theme-color" content="#10151e">/);
});

test('form field borders separate controls from adjacent dark surfaces', () => {
  const css = fixture('studio.css');
  assert.match(css, /--field-border:\s*#[a-f\d]{6};/i);
  assert.match(css, /select, input\[type="search"\]\s*\{[^}]*border:\s*1px solid var\(--field-border\)/);
  for (const background of ['inset', 'panel']) {
    const ratio = contrast(paletteColor(css, 'field-border'), paletteColor(css, background));
    assert.ok(ratio >= 3, `Expected --field-border against --${background} to reach 3:1, got ${ratio.toFixed(2)}:1`);
  }
});

test('clip buttons retain a visible inset focus indicator inside the clipped arrangement', () => {
  const css = fixture('studio.css');
  assert.match(css, /\.arrangement\s*\{[^}]*overflow:\s*hidden/);
  assert.match(css, /\.clip-button:focus-visible\s*\{[^}]*outline-offset:\s*-\d+px[^}]*box-shadow:\s*inset 0 0 0 2px var\(--focus\)/,
    'Expected the focused clip to draw its ring inward, where the arrangement cannot clip it');
});

test('the editor workflow presents the five ordered per-track steps', () => {
  const links = [...html.matchAll(/href="#([\w-]+)" data-workspace(?: aria-current="page")?>([\s\S]*?)<\/a>/g)];
  assert.deepEqual(links.map(([, route]) => route), [
    'source-check', 'restoration', 'warp', 'hot-cues-grid', 'tags',
  ]);
  assert.deepEqual(links.map(([, , label]) => label.replace(/<[^>]+>/g, '').trim()), [
    'Comprobación de origen', 'Restauración', 'Ajuste de tempo', 'Edición de Hot Cues / cuadrícula', 'Etiquetas',
  ]);
  assert.match(html, /id="workspace"[^>]*aria-live="polite"/);
});

test('the shell uses desktop IDE regions rather than dashboard navigation', () => {
  assert.match(html, /class="activity-bar"[^>]*aria-label="Barra de actividades"/);
  assert.match(html, /class="explorer-sidebar"[^>]*aria-label="Explorador"/);
  assert.match(html, /class="editor-tabs"[^>]*aria-label="Pestañas del editor"/);
  assert.match(html, /class="editor-breadcrumbs"/);
  assert.match(html, /<main id="workspace"[^>]*class="editor-canvas"/);
  assert.match(html, /id="inspector-panel"[^>]*class="auxiliary-panel"/);
  assert.match(html, /data-inspector-dock="left"[^>]*aria-label="Mover el panel de inspección a la izquierda"/);
  assert.match(html, /data-inspector-dock="right"[^>]*aria-label="Mover el panel de inspección a la derecha"/);
  assert.match(html, /id="inspector-size" type="range"/);
  assert.match(html, /data-inspector-collapse aria-expanded="true"/);
  assert.match(html, /data-inspector-hide aria-pressed="true"/);
  assert.match(html, /class="statusbar"/);
  assert.match(fixture('app.js'), /id="save-layout"[\s\S]*?Guardar diseño/);
  assert.match(fixture('app.js'), /persist\(\);[\s\S]*?Diseño guardado para/);
});

test('the dark IDE shell keeps a single editor row without the bottom panel', () => {
  const css = fixture('studio.css');
  assert.match(html, /class="window-chrome"[\s\S]*?Barra de título de la ventana de macOS[\s\S]*?Cross Music Editor/,
    'Expected a macOS-style window strip ahead of the application title');
  assert.match(html, /class="command-bar"[\s\S]*?aria-label="Centro de comandos"[\s\S]*?Comprobación de origen/,
    'Expected a compact IDE command/title bar');
  assert.match(html, /class="explorer-sidebar"[\s\S]*?EDITORES ABIERTOS[\s\S]*?BIBLIOTECA MUSICAL/,
    'Expected Open Editors above the library tree inside Explorer');
  assert.doesNotMatch(html, /class="bottom-panel"/i,
    'Expected the bottom panel and its content to be removed');
  assert.match(css, /\.ide-shell\s*\{[^}]*grid-template-rows:\s*minmax\(0, 1fr\)/,
    'Expected the editor shell to use a single full-height row');
  assert.match(css, /\.window-chrome\s*\{[^}]*min-height:/,
    'Expected a compact dark macOS title strip');
});

test('editor steps fill the studio canvas', () => {
  const css = fixture('studio.css');
  assert.match(css, /\.editor-step\s*\{[^}]*width:\s*100%;[^}]*height:\s*100%;/,
    'Expected every editor step to occupy the full studio canvas');
});

test('the studio contains a resizable workspace without outer scrolling', () => {
  const css = fixture('studio.css');
  assert.match(css, /\.studio\s*\{[^}]*min-width:\s*0[^}]*min-height:\s*0[^}]*overflow:\s*hidden/i,
    'Expected the studio to contain its resized content without scrollbars');
  assert.match(css, /\.studio\s*>\s*#workspace\s*\{[^}]*min-width:\s*0[^}]*min-height:\s*0[^}]*overflow:\s*hidden/i,
    'Expected the workspace to shrink inside the studio without horizontal or vertical overflow');
});

test('the shell reads as a blue-accented VS Code workspace, not a purple dashboard', () => {
  const css = fixture('studio.css');
  assert.match(html, /class="explorer-sidebar" aria-label="Explorador"/,
    'Expected the left IDE tree to expose its Explorer identity');
  assert.match(css, /\.editor-tabs a\[aria-current="page"\]\s*\{[^}]*border-top-color:\s*#007acc/i,
    'Expected the active editor tab to use the familiar VS Code blue accent');
  assert.match(css, /\.ide-shell:has\(\.source-check-view\)\s*\{[^}]*grid-template-columns:\s*3rem 14rem minmax\(0, 1fr\)/i,
    'Expected Source Check to give the full remaining width to the editor canvas');
  assert.match(css, /\.ide-shell:has\(\.source-check-view\)[^}]*#inspector-panel\s*\{[^}]*display:\s*none\s*!important/i,
    'Expected Source Check to hide the Inspector panel');
  assert.match(css, /\.studio\s*\{[^}]*padding:\s*0\s*!important/i,
    'Expected the editor studio to remove its outer padding');
  assert.match(css, /\.studio\s*>\s*#workspace\s*\{[^}]*width:\s*100%[^}]*max-width:\s*none/i,
    'Expected the workspace to fill the studio width');
  assert.match(css, /\.ide-shell:has\(\.source-check-view\)\s*\{[^}]*grid-template-rows:\s*minmax\(0, 1fr\)/i,
    'Expected Source Check to use the full editor row without a bottom panel');
  assert.match(css, /@media\s*\(max-width:\s*68rem\)[\s\S]*?\.ide-shell:has\(\.source-check-view\)\s*\{[^}]*grid-template-columns:\s*2\.65rem 12rem minmax\(0, 1fr\)/i,
    'Expected Source Check to keep the editor full-width on laptop viewports');
});

test('editor screens identify read-only source inspection and preserve the shared warp map', () => {
  const app = fixture('app.js');
  assert.match(app, /function sourceCheckPage\(\)[\s\S]*?data-source-check-react-root/);
  assert.match(app, /CrossMusicSourceCheck\.mount/);
  assert.match(app, /function hotCuesGridPage\(\)[\s\S]*?mapa de referencia de tempo y ritmo/);
  assert.match(app, /data-warp-map/);
  assert.match(app, /function tagsPage\(\)[\s\S]*?Versión final seleccionada/);
  assert.match(app, /function restorationEditorPage\(\)[\s\S]*?\$\{rxWorkbench\(\)\}/);
  assert.match(app, /Vista de clips inspirada en Ableton/);
});

test('panel controls expose selection, movement, resizing, collapse, workspace storage and reset', () => {
  const app = fixture('app.js');
  assert.match(app, /data-panel-action="select"/);
  assert.match(app, /data-panel-action="move-left"/);
  assert.match(app, /data-panel-action="move-right"/);
  assert.match(app, /type="range"[^>]*data-panel-size/);
  assert.match(app, /data-panel-action="collapse"/);
  assert.match(app, /layoutKey = \(workspace\) => `cross-music-editor:layout:\$\{workspace\}`/);
  assert.match(app, /localStorage\.setItem\(layoutKey\(route\)/);
  assert.match(app, /Restablecer diseño/);
  assert.match(app, /aria-expanded=/);
});

test('metadata edits save only to the selected final-version fixture with visible feedback', () => {
  const app = fixture('app.js');
  assert.match(app, /id="final-version"/);
  assert.match(app, /data-tag-field="title"/);
  assert.match(app, /data-tag-field="artist"/);
  assert.match(app, /data-tag-field="genre"/);
  assert.match(app, /data-tag-save/);
  assert.match(app, /id="tag-status"[^>]*role="status"/);
  assert.match(app, /Etiquetas guardadas para/);
});

test('Source Check uses an isolated React component for Spek-style source inspection', () => {
  const component = fixture('source-check.react.js');
  assert.match(html, /react\.production\.min\.js/);
  assert.match(html, /react-dom\.production\.min\.js/);
  assert.match(html, /source-check\.react\.js/);
  assert.match(component, /useState/);
  assert.match(component, /spectrogram/);
  assert.match(component, /Códec actual/);
  assert.match(component, /Contenedor/);
  assert.match(component, /Estéreo/);
  assert.match(component, /2,117 kb\/s/);
  assert.match(component, /Posible procedencia con pérdida/);
  assert.match(component, /Reproductor de demostración sintética/);
  assert.match(component, /no se reproduce audio/i);
});

test('Source Check spectrogram and synthetic player expose labeled interactive controls', () => {
  const component = fixture('source-check.react.js');
  assert.match(component, /'aria-label': `Espectrograma de frecuencias/);
  assert.match(component, /Reproducir demostración sintética/);
  assert.match(component, /Buscar posición en la demostración sintética/);
  assert.match(component, /Volume/);
  assert.match(component, /Silenciar demostración sintética/);
  assert.match(component, /role: 'status'/);
  assert.match(component, /'data-testid': 'synthetic-player-state'/);
});

test('Spek canvas keeps only file facts, spectrum scales, and a black intensity plot', () => {
  const component = fixture('source-check.react.js');
  const styles = fixture('studio.css');
  assert.match(component, /className: 'source-check-breadcrumb'/);
  assert.match(component, /className: 'codec-facts'/);
  assert.match(component, /className: 'spectrogram-axis-y'/);
  assert.match(component, /className: 'spectrogram-axis-x'/);
  assert.match(styles, /\.spectrogram-db-scale\s*\{[\s\S]*color:/,
    'Expected a semantic dB scale on the right side of the spectrogram');
  assert.match(styles, /\.spectrogram-axis-x\s*\{[^}]*grid-row:\s*2/,
    'Expected time labels on the bottom edge of the spectrogram');
  assert.match(styles, /\.spectrogram-section\s*\{[^}]*background:\s*#000/i,
    'Expected a black Spek canvas surface');
  assert.match(styles, /\.spectrogram-heading\s*\{[^}]*display:\s*none/,
    'Expected the ornamental analysis heading to be removed');
  assert.match(styles, /\.source-quality-fact\s*\{[^}]*display:\s*none/,
    'Expected quality badges and explanatory evidence to be removed from the canvas');
  assert.match(styles, /\.spectrogram-legend\s*\{[^}]*display:\s*none/,
    'Expected the decorative legend and explanatory caption to be removed');
  assert.match(styles, /\.synthetic-player\s*\{[^}]*display:\s*none/,
    'Expected player controls to stay outside the Spek canvas');
  assert.match(component, /const SPEK_PALETTE = \[\s*'#1c104d',\s*'#2d2ca8',\s*'#1a73d1',\s*'#14c9dc',\s*'#38d56b',\s*'#f6ed59',\s*\]/,
    'Expected the spectrogram to declare the native Spek purple-to-yellow palette');
  assert.match(component, /SPEK_PALETTE\[Math\.min\(SPEK_PALETTE\.length - 1,/,
    'Expected energy bands to select explicit Spek palette stops');
  assert.match(styles, /\.legend-low\s*\{[^}]*background:\s*#2d2ca8;/);
  assert.match(styles, /\.legend-mid\s*\{[^}]*background:\s*#14c9dc;/);
  assert.match(styles, /\.legend-high\s*\{[^}]*background:\s*#f6ed59;/);
  assert.doesNotMatch(component, /#ffad68|#68d7cc|#81aef1|hue-rotate\(/i,
    'Expected no decorative orange/cyan/blue override or broad hue rotation');
  assert.doesNotMatch(styles, /\.legend-(?:low|mid|high)[^}]*#ffad68|\.legend-(?:low|mid|high)[^}]*#68d7cc|\.legend-(?:low|mid|high)[^}]*#81aef1|hue-rotate\(/i,
    'Expected Spek CSS to avoid the old decorative palette and hue rotation');
});

test('Spek intensity keeps its native palette without hue or saturation transforms', () => {
  const component = fixture('source-check.react.js');
  const styles = fixture('studio.css');
  assert.match(component, /const SPEK_PALETTE = \[\s*'#1c104d',\s*'#2d2ca8',\s*'#1a73d1',\s*'#14c9dc',\s*'#38d56b',\s*'#f6ed59',\s*\]/,
    'Expected deep violet, blue, cyan, green, and yellow intensity stops');
  assert.match(styles, /\.spectrogram\s*>\s*rect\s*\{\s*fill:\s*#000\s*!important;\s*\}/,
    'Expected a pure black spectrogram canvas');
  const intensityRule = styles.match(/\.spectrogram\s*>\s*g:last-child\s*\{[^}]*\}/)?.[0] ?? '';
  assert.match(intensityRule, /transform:\s*none/,
    'Expected dense spectrogram columns to remain sharp instead of blurred');
  assert.doesNotMatch(intensityRule, /filter:|hue-rotate\(|saturate\(/i,
    'Expected no blur, hue, or saturation transform on the intensity bands');
  assert.doesNotMatch(`${component}\n${styles}`, /#ffad68|#68d7cc|#81aef1/i,
    'Expected no decorative pink, orange, or unrelated legacy accent bands');
});

test('Spek canvas renders dense vertical texture, two-line metadata, and a labeled dB color scale', () => {
  const component = fixture('source-check.react.js');
  const styles = fixture('studio.css');
  assert.match(component, /const columns = 256;/,
    'Expected enough narrow time columns to avoid broad spectral blobs');
  assert.match(component, /const rows = 64;/,
    'Expected fine frequency resolution across the spectrogram');
  assert.match(component, /\['24 kHz', '20 kHz', '10 kHz', '1 kHz', '0 Hz'\]/,
    'Expected the frequency axis to cover 0–24 kHz');
  assert.match(component, /className: 'spectrogram-db-scale'/,
    'Expected a semantic right-side dynamic-range scale');
  assert.match(component, /\['0 dB', '−20 dB', '−40 dB', '−60 dB', '−80 dB', '−100 dB', '−120 dB'\]/,
    'Expected readable dB labels spanning 0 to −120 dB');
  assert.match(component, /className: 'spectrogram-color-legend'/,
    'Expected a dedicated narrow color legend at the far right');
  assert.match(styles, /\.source-fact-strip\s*\{[^}]*grid-template-rows:\s*auto\s+auto/,
    'Expected the absolute file path and codec facts to occupy two distinct lines');
  assert.match(styles, /\.spectrogram-frame\s*\{[^}]*grid-template-columns:[^;]*2\.7rem[^;]*\.55rem/,
    'Expected separate dB labels and a narrow color legend beyond the plot');
  assert.match(styles, /\.spectrogram-db-scale\s*\{[^}]*grid-column:\s*3/,
    'Expected the decibel scale between the plot and the far-right color legend');
  assert.match(styles, /\.spectrogram-color-legend\s*\{[^}]*linear-gradient\(/,
    'Expected the legend to communicate intensity with the native Spek gradient');
  assert.match(styles, /linear-gradient\(to top,\s*#1c104d[^;]*#2d2ca8[^;]*#1a73d1[^;]*#14c9dc[^;]*#38d56b[^;]*#f6ed59/,
    'Expected the color legend to preserve every required Spek palette stop in order');
});

test('Spek reconstruction uses a native-style toolbar and a continuous full-width spectrogram', () => {
  const app = fixture('app.js');
  const styles = fixture('studio.css');
  assert.match(app, /class="spek-toolbar"[\s\S]*?class="spek-toolbar-title"[\s\S]*?Spek/,
    'Expected compact Open, Save, Help controls and a centered Spek title');
  assert.match(app, /class="spek-toolbar-actions"[\s\S]*?Abrir[\s\S]*?Guardar[\s\S]*?Ayuda/,
    'Expected compact Open, Save, and Help controls');
  assert.match(styles, /\.spek-toolbar\s*\{[^}]*background:\s*#dedede/i,
    'Expected the Spek toolbar to use a pale gray native-style surface');
  assert.match(styles, /\.spek-toolbar-action\[aria-label="Abrir archivo"\]::before\s*\{[^}]*content:/,
    'Expected a decorative Open icon while retaining the control accessible name');
  assert.match(styles, /\.spek-toolbar-action\[aria-label="Guardar análisis"\]::before\s*\{[^}]*content:/,
    'Expected a decorative Save icon while retaining the control accessible name');
  assert.match(styles, /\.spectrogram\s*>\s*g:last-child\s*\{[^}]*transform:\s*none/,
    'Expected dense spectrogram columns to remain sharp instead of blending into soft blobs');
  assert.match(styles, /\.spectrogram\s*\{[^}]*width:\s*100%/,
    'Expected the plot to span the full analysis width');
  assert.doesNotMatch(styles, /\.spectrogram\s*\{[^}]*border-radius:/,
    'Expected no rounded dashboard card around the plot');
});

test('Fakin mode switch is right-aligned and exposes an accessible selected state', () => {
  const app = fixture('app.js');
  const styles = fixture('studio.css');
  const page = app.match(/function sourceCheckPage\(\)\s*\{([\s\S]*?)\n  \}/)?.[1] ?? '';
  assert.match(page, /class="spek-toolbar"[\s\S]*data-source-mode="spek"[\s\S]*data-source-mode="fakin"/,
    'Expected Spek and Fakin mode controls in the Source Check toolbar');
  assert.match(page, /data-source-mode="spek"[^>]*aria-pressed="true"/,
    'Expected Spek to be programmatically selected initially');
  assert.match(page, /data-source-mode="fakin"[^>]*aria-pressed="false"/,
    'Expected Fakin mode to expose its unselected state initially');
  assert.match(styles, /\.spek-toolbar-mode-switch\s*\{[^}]*margin-left:\s*auto/,
    'Expected the mode switch to align to the toolbar right edge');
});

test('Fakin surface contains the synthetic library and all requested metadata with a visual-only player', () => {
  const app = fixture('app.js');
  const surface = app.match(/id="fakin-library-view"([\s\S]*?)<\/section>/)?.[1] ?? '';
  for (const marker of [
    'Carpetas', 'Buscar', 'Estado', 'Calidad', 'Artista', 'Título', 'Nombre del archivo',
    'Álbum', 'Ruta', 'Frecuencia de muestreo', 'Bits por muestra', 'Duración', 'Tamaño', 'Fecha',
    'Silencio', 'Recorte', 'Recorte máx.', 'Comentarios',
  ]) assert.ok(app.includes(marker), `Expected Fakin mode to show ${marker}`);
  assert.match(surface, /class="fakin-player"/, 'Expected the visual-only bottom player');
  assert.doesNotMatch(surface, /source-preview-artwork/, 'Cover art remains outside this surface');
});

test('Fakin includes the observed reference columns in their displayed order', () => {
  const app = fixture('app.js');
  const columns = app.match(/const fakinColumns = \[([\s\S]*?)\];/)?.[1] ?? '';
  const expected = ['Estado', 'Artista', 'Título', 'Nombre del archivo', 'Álbum', 'Ruta', 'Frecuencia de muestreo', 'Bits por muestra', 'Nombre de archivo y ruta de ac...', 'Duración', 'Tamaño', 'Fecha', 'Silencio', 'Recorte', 'Recorte máx.', 'Comentarios', 'Tasa de bits / Bit...', 'Duración r...', 'Tasa de bits real / Bitrat...', 'Extensión de arc...', 'Género', 'Frecuencia', 'ReplayGain (Canci...', 'ReplayGain (Alb...', 'Channelmo...', 'Conductor', 'Compositor', 'Año', 'Número de pi...', 'Artista de un ál...', 'vbr', 'Vendor', 'Image co...', 'BPM'];
  assert.deepEqual([...columns.matchAll(/'([^']+)'/g)].map((match) => match[1]), expected);
  const { node } = renderWorkspace('source-check');
  node('.spek-toolbar').fire('click', { target: { closest: (selector) => selector === '[data-source-mode]' ? { dataset: { sourceMode: 'fakin' } } : null } });
  const row = node('#fakin-file-table-body').innerHTML.match(/<tr[^>]*>(.*?)<\/tr>/)?.[1] ?? '';
  assert.equal((row.match(/<td>/g) ?? []).length, expected.length);
});

test('Fakin table keeps compact single-line rows and honors individual column widths', () => {
  const styles = fixture('studio.css');
  assert.match(styles, /\.fakin-file-table\s*\{[^}]*width:\s*calc\(/,
    'Expected table width to derive from its resizable columns');
  assert.match(styles, /\.fakin-file-table th:first-child\s*\{[^}]*width:\s*auto/,
    'Expected the global 55% first-header width to be overridden');
  assert.match(styles, /\.fakin-file-table th,\s*\.fakin-file-table td\s*\{[^}]*white-space:\s*nowrap[^}]*text-overflow:\s*ellipsis/,
    'Expected compact, truncated single-line metadata cells');
});

test('Fakin metadata columns start with balanced practical widths', () => {
  const app = fixture('app.js');
  const widths = app.match(/const fakinInitialColumnWidths = \[([^\]]+)\]/)?.[1]
    .split(',').map(Number) ?? [];
  assert.equal(widths.length, 34, 'Expected one initial width for each metadata column');
  assert.ok(widths[1] >= 150 && widths[2] >= 170 && widths[3] >= 190 && widths[5] >= 190,
    'Expected artist, title, filename, and path to have generous initial widths');
  for (const index of [0, 6, 7, 11, 12, 13, 14]) {
    assert.ok(widths[index] <= 140, `Expected technical/status column ${index + 1} to stay compact`);
  }
});

test('Fakin metadata headers expose individually accessible resize controls', () => {
  const app = fixture('app.js');
  const styles = fixture('studio.css');
  assert.match(app, /data-fakin-resize="\$\{index\}"[^>]*aria-label="Cambiar ancho de/,
    'Expected a named keyboard-operable resize control in every metadata header');
  assert.match(app, /aria-valuemin=/,
    'Expected resize controls to communicate their bounded width state');
  assert.match(styles, /\.fakin-column-resizer[\s\S]*?cursor:\s*col-resize/,
    'Expected a visible mouse resize affordance');
});

test('Fakin resize state updates only the selected metadata column', () => {
  const app = fixture('app.js');
  assert.match(app, /function resizeFakinColumn\(index, width\)/,
    'Expected one isolated width update operation for a selected column');
  assert.match(app, /--fakin-column-width-\$\{index\}/,
    'Expected each column width to be stored independently in a CSS custom property');
  assert.match(app, /data-fakin-resize[\s\S]*?ArrowLeft[\s\S]*?ArrowRight/,
    'Expected keyboard arrows to adjust the focused column without affecting others');
});

test('Fakin pointer and keyboard resizing change only the active column', () => {
  const { node, windowEvents } = renderWorkspace('source-check');
  node('.spek-toolbar').fire('click', {
    target: { closest: (selector) => selector === '[data-source-mode]' ? { dataset: { sourceMode: 'fakin' } } : null },
  });
  const table = node('.fakin-file-table');
  const view = node('#fakin-library-view');
  assert.equal(table.style.properties['--fakin-column-width-0'], '90px');
  assert.equal(table.style.properties['--fakin-column-width-1'], '190px');
  const handle = { dataset: { fakinResize: '0' } };
  view.fire('pointerdown', {
    target: { closest: (selector) => selector === '[data-fakin-resize]' ? handle : null },
    clientX: 100, preventDefault() {},
  });
  windowEvents.get('pointermove')({ clientX: 145 });
  windowEvents.get('pointerup')();
  assert.equal(table.style.properties['--fakin-column-width-0'], '135px');
  assert.equal(table.style.properties['--fakin-column-width-1'], '190px');

  view.fire('keydown', {
    target: { closest: (selector) => selector === '[data-fakin-resize]' ? handle : null },
    key: 'ArrowRight', preventDefault() {},
  });
  assert.equal(table.style.properties['--fakin-column-width-0'], '147px');
  assert.equal(table.style.properties['--fakin-column-width-1'], '190px');
});

test('Fakin horizontal scrolling stays inside the metadata table region', () => {
  const styles = fixture('studio.css');
  assert.match(styles, /\.fakin-table-wrap\s*\{[^}]*overflow-x:\s*auto/,
    'Expected horizontal overflow to be scrollable in the table region');
  assert.match(styles, /\.fakin-library-view\s*\{[^}]*overflow:\s*hidden/,
    'Expected the Fakin view to contain the table overflow instead of expanding the page');
});

test('Fakin and Spek controls toggle the active view and their accessible state', () => {
  const { node } = renderWorkspace('source-check');
  const spek = node('[data-source-mode="spek"]');
  const fakin = node('[data-source-mode="fakin"]');
  const spekCanvas = node('[data-source-check-react-root]');
  const fakinCanvas = node('#fakin-library-view');
  assert.equal(spekCanvas.hidden, false);
  assert.equal(fakinCanvas.hidden, true);

  node('.spek-toolbar').fire('click', {
    target: { closest: (selector) => selector === '[data-source-mode]' ? { dataset: { sourceMode: 'fakin' } } : null },
  });
  assert.equal(spek.attributes['aria-pressed'], 'false');
  assert.equal(fakin.attributes['aria-pressed'], 'true');
  assert.equal(spekCanvas.hidden, true);
  assert.equal(fakinCanvas.hidden, false);

  node('.spek-toolbar').fire('click', {
    target: { closest: (selector) => selector === '[data-source-mode]' ? { dataset: { sourceMode: 'spek' } } : null },
  });
  assert.equal(spek.attributes['aria-pressed'], 'true');
  assert.equal(fakin.attributes['aria-pressed'], 'false');
  assert.equal(spekCanvas.hidden, false);
  assert.equal(fakinCanvas.hidden, true);
});

test('Source Check React receives the selected file, folder breadcrumb, and synthetic quality facts', () => {
  const component = fixture('source-check.react.js');
  const styles = fixture('studio.css');
  const app = fixture('app.js');
  assert.match(component, /function mount\(target, initialSource\)/,
    'Expected the React root to accept the current vanilla Source Check selection');
  assert.match(component, /update\(source\)/,
    'Expected the mounted React root to expose a selection update');
  assert.match(component, /'data-testid': 'source-check-breadcrumb'/,
    'Expected React to render the selected folder and filename breadcrumb');
  assert.match(component, /h\('span', null, `\/synthetic-media\/\$\{source\.folderPath\}\/\$\{source\.filename\}`\)/,
    'Expected the first visible metadata line to be an absolute, clearly synthetic demo path');
  assert.doesNotMatch(component, /h\('span', null, source\.folderPath\)/,
    'A relative folder and filename must not regress as the visible first line');
  assert.match(component, /h\('dl', \{ className: 'codec-facts' \}/,
    'Expected codec and stream facts to occupy the second metadata line');
  assert.match(styles, /\.source-fact-strip\s*\{[^}]*grid-template-rows:\s*auto\s+auto/,
    'Expected distinct path and codec/facts rows');
  assert.match(styles, /\.codec-facts\s*\{[^}]*flex-wrap:\s*wrap/,
    'Expected codec facts to wrap rather than overflow at narrow widths');
  assert.match(component, /aria-label': `?Espectrograma[^\n]*0 Hz[^\n]*24 kHz[^\n]*sintética/i,
    'Expected the spectrogram accessible name to explain its synthetic meaning and 0–24 kHz extent');
  assert.doesNotMatch(component, /className: 'spectrogram-axis-y', 'aria-hidden': 'true'/,
    'Expected the frequency scale labels to remain available to assistive technology');
  assert.match(component, /'data-quality-state': source\.quality\.id/,
    'Expected React to render the selected file quality state');
  assert.match(component, /source\.quality\.evidence/,
    'Expected React to render the selected file synthetic quality evidence');
  assert.match(component, /source\.duration \* index \/ 7/,
    'Expected spectrogram time ticks to span the selected track duration');
  assert.match(component, /h\(SyntheticPlayer, \{ duration: source\.duration, filename: source\.filename \}\)/,
    'Expected the visual-only player timeline to use the selected duration');
  assert.match(app, /function sourceCheckState\(item = selectedSourceTrack\(\)\)/,
    'Expected app.js to map the existing vanilla selection into React props');
  assert.match(app, /sourceCheckReact\?\.update\(sourceCheckState\(item\)\)/,
    'Expected vanilla file and folder changes to synchronize the React root');
  assert.match(app, /sourceCheckState\(\)/,
    'Expected the React root to mount with the existing selected file and folder');

  const { node, sourceCheckUpdates } = renderWorkspace('source-check');
  const inspector = node('#inspector-panel');
  inspector.fire('click', {
    target: { closest: (selector) => selector === '[data-source-file]'
      ? { dataset: { sourceFile: 'low-current' } } : null },
  });
  assert.deepEqual(plain(sourceCheckUpdates.at(-1)), {
    filename: 'Low Current.wav', artist: 'Static Palm', type: 'Dub Techno', duration: 252,
    folderPath: 'Música',
    quality: {
      id: 'review', icon: '!', label: 'Revisar',
      evidence: 'Archivo de prueba: la posible procedencia no se ha podido determinar.',
    },
  }, 'Expected the React root to receive the selected file facts and quality evidence');

  node('#library-folder-list').fire('click', {
    target: { closest: () => ({ dataset: { libraryFolder: 'techno' } }) },
  });
  assert.equal(sourceCheckUpdates.at(-1).folderPath, 'Música/Techno',
    'Expected the React breadcrumb to follow the selected vanilla folder');
});

test('Source Check inspector provides a folder-scoped synthetic library and Health tab', () => {
  const app = fixture('app.js');
  assert.match(app, /role="tablist"[^`]*Panel de inspección de comprobación de origen/,
    'Expected the right inspector to expose Library and Health tabs');
  assert.match(app, /data-source-folder=/,
    'Expected selectable synthetic folders');
  assert.match(app, /data-source-file=/,
    'Expected selectable synthetic file rows');
  assert.match(app, /sourceFilesForFolder\(sourceFolderId\)/,
    'Expected file rows to be scoped to the selected folder');
  assert.match(app, /Carpeta actual/,
    'Expected the selected folder path to be visible');
});

test('the static library rail selects synthetic folders and shows their scoped demo files', () => {
  assert.match(html, /id="library-folder-list"[^>]*role="group"[^>]*aria-label="Carpetas de la biblioteca de demostración"/);
  assert.match(html, /data-library-folder="all"[^>]*aria-pressed="true"/);
  assert.match(html, /id="library-folder-path"[^>]*>Música<\/strong>/);
  assert.match(html, /id="library-folder-files"[\s\S]*Night Transit\.wav/);
  const app = fixture('app.js');
  assert.match(app, /function renderLibraryFolder\(folderId\)/);
  assert.match(app, /closest\('\[data-library-folder\]'\)/);
  assert.match(app, /aria-pressed=/);
  assert.match(app, /library-folder-path/);
  assert.match(app, /function bindLibraryFolders\(\)/);
});

test('Source Check presents a searchable central file table scoped to the selected folder', () => {
  const app = fixture('app.js');
  const page = app.match(/function sourceCheckPage\(\)\s*\{([\s\S]*?)\n  \}/)?.[1] ?? '';
  assert.match(page, /id="source-file-search"[^>]*type="search"/,
    'Expected a labelled search control in the central file table');
  assert.match(page, /<table[^>]*aria-label="Archivos sintéticos/,
    'Expected the synthetic files to be presented as a table');
  for (const heading of ['Artista', 'Título', 'Nombre de archivo']) {
    assert.match(page, new RegExp(`<th[^>]*>${heading}<\\/th>`), `Expected a ${heading} column`);
  }
  assert.match(app, /function renderSourceFileTable\(\)/,
    'Expected the central table renderer to use the selected folder');
  assert.match(app, /sourceFilesForFolder\(sourceFolderId\)[\s\S]*\.filter\(\(file\) => sourceFileMatchesQuery\(file, sourceFileQuery\)\)/,
    'Expected search results to be filtered within the selected folder');
  assert.match(app, /\[item\.artist, item\.title, `\$\{item\.title\}\.wav`\]/,
    'Expected search to cover artist, title, and the displayed filename');
  assert.match(app, /data-source-table-file=/,
    'Expected each synthetic file row to be selectable');
  assert.match(app, /const selected = file\.id === sourceFileId;[\s\S]*aria-pressed="\$\{selected\}"/,
    'Expected the selected synthetic file to have a programmatic selected state');
  assert.match(app, /function bindSourceCheck\(\)/,
    'Expected the central search and file selection to be bound independently of React');
});

test('Source Check specs and toolbar controls are presented in Spanish', () => {
  const app = fixture('app.js');
  assert.match(app, /label:\s*'Origen seleccionado'/,
    'Expected the selected-source specification label in Spanish');
  assert.match(app, />Diseño<|>Guardar diseño<|>Restablecer diseño</,
    'Expected layout controls in Spanish');
  assert.match(app, /aria-label="Abrir archivo"[\s\S]*?>Abrir<[\s\S]*?aria-label="Guardar análisis"[\s\S]*?>Guardar<[\s\S]*?aria-label="Ayuda"[\s\S]*?>Ayuda</,
    'Expected Spek toolbar controls in Spanish');
  assert.match(app, /Archivos de la carpeta seleccionada[\s\S]*?Buscar artista, título o nombre de archivo[\s\S]*?Buscar en esta carpeta[\s\S]*?Artista[\s\S]*?Título[\s\S]*?Nombre de archivo[\s\S]*?Comprobación de origen/,
    'Expected the Source Check table controls in Spanish');
});

test('Source Check search and selection stay within the chosen synthetic folder', () => {
  const { node } = renderWorkspace('source-check');
  const search = node('#source-file-search');
  search.value = 'mara';
  search.fire('input');
  assert.match(node('#source-file-table-body').innerHTML, /Night Transit|After the Signal/);
  assert.doesNotMatch(node('#source-file-table-body').innerHTML, /Low Current/);

  search.value = '';
  search.fire('input');
  node('#library-folder-list').fire('click', {
    target: { closest: () => ({ dataset: { libraryFolder: 'techno' } }) },
  });
  const rows = node('#source-file-table-body').innerHTML;
  assert.match(rows, /Low Current/);
  assert.match(rows, /Silver Boundary/);
  assert.doesNotMatch(rows, /Night Transit|Glass Recall/);
  assert.match(rows, /data-source-table-file="low-current"[^>]*aria-pressed="true"/,
    'Expected folder changes to select a file that belongs to the new folder');

  node('#source-file-table').fire('click', {
    target: { closest: () => ({ dataset: { sourceTableFile: 'night-transit' } }) },
  });
  assert.match(node('#source-file-table-body').innerHTML,
    /data-source-table-file="low-current"[^>]*aria-pressed="true"/,
    'Expected an out-of-folder file to remain unselectable');
  node('#source-file-table').fire('click', {
    target: { closest: () => ({ dataset: { sourceTableFile: 'silver-boundary' } }) },
  });
  assert.match(node('#source-file-table-body').innerHTML,
    /data-source-table-file="silver-boundary"[^>]*aria-pressed="true"/);
});

test('Source Check rows show illustrative condition evidence and selection updates source details', () => {
  const app = fixture('app.js');
  for (const status of ['Healthy', 'Review', 'Poor']) {
    assert.match(app, new RegExp(`condition:\\s*'${status}'`), `Expected the ${status} demo condition`);
  }
  assert.match(app, /Evidencia de demostración|Archivo de prueba/,
    'Expected condition evidence to be labeled as illustrative demo data');
  assert.match(app, /function updateSourceCheckDetails\(item\)/,
    'Expected a narrow integration to update React-rendered source facts');
  assert.match(app, /querySelector\('#source-check-title'\)/,
    'Expected selected filenames to update the central Source Check title');
  assert.match(app, /item\.artist.*item\.type.*time\(item\.duration\)/,
    'Expected selected artist and duration to update with the filename');
  assert.match(app, /querySelector\('#breadcrumb-file'\)/,
    'Expected the selected demo filename to update the editor breadcrumb');
  assert.match(app, /selectSourceFile\(file\)/,
    'Expected selecting a file row to update the central track details');
});

test('Source Check maps synthetic quality icons, labels, and evidence to each selected file', () => {
  const { node } = renderWorkspace('source-check');
  const table = node('#source-file-table');
  const initialRows = node('#source-file-table-body').innerHTML;
  assert.match(initialRows, /source-quality-icon[^>]*aria-hidden="true"/,
    'Expected each file quality state to have a decorative status icon');
  assert.match(initialRows, /source-quality-label[^>]*>Correcto<\/span>/,
    'Expected the file table to spell out quality states');
  assert.match(initialRows, /data-quality-state="healthy"/,
    'Expected quality state to be represented by a stable state value');
  for (const [state, label] of [['healthy', 'Correcto'], ['review', 'Revisar'], ['poor', 'Deficiente']]) {
    assert.match(initialRows, new RegExp(`data-quality-state="${state}"[\\s\\S]*?source-quality-label[^>]*>${label}<\\/span>`),
      `Expected the ${label} state to have an explicit table label`);
  }

  table.fire('click', {
    target: { closest: () => ({ dataset: { sourceTableFile: 'low-current' } }) },
  });
  assert.match(node('#source-file-table-body').innerHTML,
    /data-source-table-file="low-current"[^>]*aria-pressed="true"/,
    'Expected selecting a file to update the selected row');
  node('#inspector-panel').fire('click', {
    target: { closest: () => ({ dataset: { sourceTab: 'health' } }) },
  });
  const health = node('#inspector-panel .inspector-content').innerHTML;
  assert.match(health, /source-quality-review[^>]*data-quality-state="review"/,
    'Expected the selected file quality state in the Health inspector');
  assert.match(health, /posible procedencia no se ha podido determinar/i,
    'Expected evidence to map to the selected file rather than the initial file');
});

test('Source Check preview shows synthetic artwork and follows the selected file metadata', () => {
  const { node } = renderWorkspace('source-check');
  const preview = node('#source-preview-panel');
  assert.match(preview.innerHTML, /source-preview-artwork[^>]*role="img"/,
    'Expected a labeled synthetic artwork placeholder');
  assert.match(preview.innerHTML, /Night Transit\.wav/);
  assert.match(preview.innerHTML, /Mara Vale/);
  assert.match(preview.innerHTML, /Deep House/);

  node('#source-file-table').fire('click', {
    target: { closest: () => ({ dataset: { sourceTableFile: 'low-current' } }) },
  });

  assert.match(preview.innerHTML, /Low Current\.wav/,
    'Expected the preview filename to follow central table selection');
  assert.match(preview.innerHTML, /Static Palm/);
  assert.match(preview.innerHTML, /Submerged Lines/);
  assert.match(preview.innerHTML, /Dub Techno/);
  assert.match(preview.innerHTML, /data-source-preview-file="low-current"/);
  assert.doesNotMatch(preview.innerHTML, /Night Transit\.wav/);

  const css = fixture('studio.css');
  assert.match(css, /\.source-library-stage\s*\{[^}]*grid-template-columns:/,
    'Expected the preview pane to sit beside the file table on desktop');
  assert.match(css, /\.source-library-stage\s*\{\s*grid-template-columns:\s*minmax\(0, 1fr\);\s*\}/,
    'Expected the preview to stack with the file table on narrower screens');
});

test('Source Check preview includes a mock transport and technical file metadata', () => {
  const app = fixture('app.js');
  assert.match(app, /source-preview-transport/, 'Expected a dedicated bottom transport in the selected-file preview');
  assert.match(app, /aria-label="\$\{playLabel\}" aria-pressed="\$\{sourcePreviewPlaying\}"/,
    'Expected the play-looking control to expose its current accessible state');
  assert.match(app, /type="range"[^>]*aria-label="Posición de la previsualización sintética"/,
    'Expected an accessible synthetic timeline');
  assert.match(app, /source-preview-format/, 'Expected the file format to be visible');
  assert.match(app, /source-preview-sample-rate/, 'Expected the sample rate to be visible');
  assert.match(app, /source-preview-bit-depth/, 'Expected the bit depth to be visible');
  assert.match(app, /data-source-preview-file="\$\{file\.id\}"[\s\S]*?source-preview-transport/,
    'Expected the transport to render from the currently selected source file');
  assert.match(app, /sourcePreviewPlaying \? 'Pausar previsualización sintética' : 'Reproducir previsualización sintética'/,
    'Expected the mock control to expose a distinct pressed state');
  assert.match(app, /sourcePreviewPlaying = !sourcePreviewPlaying/,
    'Expected the control to toggle only its visual mock state');
  assert.match(app, /sourcePreviewPosition = 0/,
    'Expected a newly selected file to reset the synthetic position');
  assert.match(app, /Previsualización ilustrativa · no se reproduce audio/,
    'Expected the preview to state clearly that the control does not play audio');
});


test('Fakin reference toolbar and player expose labeled visual-only controls and quality indicators', () => {
  const app = fixture('app.js');
  const styles = fixture('studio.css');
  for (const label of ['Abrir carpeta', 'Analizar', 'Limpiar lista', 'Guardar lista', 'Deficiente', 'Revisar', 'Correcto', 'Sin analizar', 'Anterior', 'Detener', 'Reproducir', 'Siguiente']) {
    assert.ok(app.includes(`aria-label="${label}`), `Expected accessible control: ${label}`);
  }
  assert.match(app, /class="fakin-toolbar"/);
  assert.match(app, /class="fakin-player"/);
  assert.match(app, /data-fakin-transport/);
  assert.match(app, /fakin-quality-icon/);
  assert.match(app, /solo visual|Solo visual/);
  for (const quality of ['Healthy', 'Review', 'Poor']) assert.match(styles, new RegExp(`fakin-quality-${quality}`));
});

test('Fakin mode updates the toolbar button rather than the containing editor', () => {
  const app = fixture('app.js');
  assert.match(app, /document\.querySelector\('\.spek-toolbar'\)\?\.querySelector\(`\[data-source-mode=/);
});

test('Hot Cues deck shares interpolated Warp timing without moving cue audio positions', () => {
  assert.equal(typeof model.warp.gridPositions, 'function');
  const points = [9, 30, 57, 81];
  const before = plain(model.warp.gridPositions(points, [0, 0, 0, 0]));
  const after = plain(model.warp.gridPositions(points, [0, 4, 0, 0]));
  assert.equal(before[4], 30);
  assert.equal(after[4], 34);
  assert.notEqual(before[3], after[3], 'Intermediate beat lines follow the edited Warp map');
  const rendered = renderWorkspace('hot-cues-grid').html;
  for (const marker of ['data-cue-overview', 'data-cue-phrases', 'data-cue-ruler', 'data-cue-comment', 'data-cue-palette', 'data-grid-edit']) assert.ok(rendered.includes(marker), marker);
  assert.equal((rendered.match(/data-hot-cue=/g) || []).length, 8);
  assert.match(rendered, /data-cue-time="0"/);
});

test('Hot Cues uses the marked Rekordbox ordering and compact two-column cue grid', () => {
  const rendered = renderWorkspace('hot-cues-grid').html;
  const css = fixture('studio.css');
  assert.ok(rendered.indexOf('data-warp-map="shared"') < rendered.indexOf('class="deck-identity"'));
  assert.ok(rendered.indexOf('class="deck-identity"') < rendered.indexOf('data-cue-overview'));
  assert.ok(rendered.indexOf('data-cue-overview') < rendered.indexOf('data-cue-phrases'));
  assert.equal((rendered.match(/data-cue-color=/g) || []).length, 16);
  assert.match(css, /\.deck-cue-table\s*\{[^}]*grid-template-rows:\s*repeat\(4,/);
  assert.match(css, /\.deck-palette\s*\{[^}]*grid-template-columns:\s*repeat\(4,/);
});

test('Cue Edit stretches its eight entries to the adjacent editor without affecting Grid Edit', () => {
  const css = fixture('studio.css');
  const rule = css.match(/\.cue-deck \.deck-cue-table\s*\{([^}]*)\}/)?.[1] || '';
  assert.match(rule, /align-self:\s*stretch/);
  assert.match(rule, /grid-template-rows:\s*repeat\(4,\s*minmax\(2rem,\s*1fr\)\)/);
  assert.match(css, /\.cue-deck \.deck-cue-row\s*\{[^}]*min-height:\s*2rem/);
  assert.match(css, /\.cue-deck \.deck-cue-row\s*\{[^}]*font:\s*\.78rem/);
  assert.match(css, /\.cue-deck \.deck-cue-row span:nth-child\(2\)\s*\{[^}]*text-overflow:\s*ellipsis/);
});

test('Grid Edit shifts the shared synthetic map in milliseconds with bounded undo, redo and lock', () => {
  const points = [9, 30, 57, 81];
  const offsets = [0, 0, 0, 0];
  const editor = model.warp.createGridEditor(points, offsets, 228);
  const original = plain(model.warp.gridPositions(points, offsets));
  assert.equal(editor.shift(3), true);
  const shifted = plain(model.warp.gridPositions(points, offsets));
  shifted.forEach((point, i) => assert.ok(Math.abs(point - original[i] - 0.003 / 228 * 100) < 1e-10));
  assert.equal(editor.undo(), true);
  assert.deepEqual(plain(offsets), [0, 0, 0, 0]);
  assert.equal(editor.redo(), true);
  editor.locked = true;
  assert.equal(editor.shift(-1), false);
  assert.equal(editor.undo(), false);
  editor.locked = false;
  assert.equal(editor.undo(), true);
  offsets[1] = 2; // An independent Warp edit invalidates Grid Edit history.
  assert.equal(editor.redo(), false);
  assert.equal(offsets[1], 2);
  assert.equal(editor.shift(-100000), false);
});

test('Hot Cues prioritizes the waveform without removing accessible orientation or layout feedback', () => {
  const rendered = renderWorkspace('hot-cues-grid').html;
  assert.doesNotMatch(rendered, /class="page-head"|class="layout-toolbar"/);
  assert.match(rendered, /<h1[^>]*class="visually-hidden"[^>]*>Edición de Hot Cues \/ cuadrícula<\/h1>/);
  assert.match(rendered, /id="layout-status"[^>]*role="status"/);
  for (const route of ['warp', 'tags']) {
    const other = renderWorkspace(route).html;
    assert.match(other, /class="page-head"/);
    assert.match(other, /class="layout-toolbar"/);
    assert.match(other, /id="save-layout"/);
    assert.match(other, /id="reset-layout"/);
  }
  assert.match(fixture('studio.css'), /\[data-editor-step="hot-cues-grid"\] \.cue-deck \.deck-wave\.grid-wave\s*\{[^}]*calc\(clamp\(9rem, 22vh, 14rem\) \+ 7\.2rem\)/);
});

test('Grid Edit exposes reference shift, undo, redo and lock controls', () => {
  const rendered = renderWorkspace('hot-cues-grid').html;
  for (const value of ['-3', '-1', '1', '3']) assert.ok(rendered.includes(`data-grid-shift="${value}"`));
  for (const id of ['grid-undo', 'grid-redo', 'grid-lock']) assert.ok(rendered.includes(`id="${id}"`));
});

test('single reference deck exposes a compact Grid Edit matrix and switchable Cue Edit', () => {
  const rendered = renderWorkspace('hot-cues-grid').html;
  assert.equal((rendered.match(/data-warp-map="shared"/g) || []).length, 1);
  assert.equal((rendered.match(/class="deck-identity"/g) || []).length, 1);
  assert.match(rendered, /class="grid-edit-matrix"/);
  assert.match(rendered, /data-deck-mode="cues"[^>]*>CUE EDIT/);
  assert.match(rendered, /data-deck-mode="grid"[^>]*>GRID EDIT/);
  assert.match(rendered, /data-grid-placeholder[^>]*disabled/);
  assert.doesNotMatch(rendered, /class="(?:library-table|file-browser)"/);
});

test('synthetic phrase editor cuts the selected segment, changes type and clears only its label', () => {
  const editor = model.phrases.createEditor(100, [{ start: 0, type: 'INTRO' }, { start: 50, type: 'CHORUS' }]);
  assert.equal(editor.cut(), true);
  assert.deepEqual(plain(editor.segments), [{ start: 0, type: 'INTRO' }, { start: 25, type: 'INTRO' }, { start: 50, type: 'CHORUS' }]);
  assert.equal(editor.selected, 1);
  assert.equal(editor.setType('BRIDGE'), true);
  assert.equal(editor.segments[1].type, 'BRIDGE');
  assert.equal(editor.setType('UNKNOWN'), false);
  assert.equal(editor.clear(), true);
  assert.equal(editor.segments[1].type, null);
  assert.equal(editor.clear(), false);
  assert.equal(editor.select(99), false);
  assert.equal(editor.segments[2].type, 'CHORUS');
});

test('Grid Edit presents synthetic Phrase Edit controls and selectable phrases', () => {
  const rendered = renderWorkspace('hot-cues-grid').html;
  for (const marker of ['data-phrase-cut', 'data-phrase-clear', 'data-phrase-type', 'data-phrase-select', 'data-phrase-status']) assert.ok(rendered.includes(marker), marker);
  assert.match(rendered, /PHRASE EDIT/);
  assert.match(rendered, /demostración/i);
});

test('Rekordbox deck colors downbeats red and the next three beats white', () => {
  const rendered = renderWorkspace('hot-cues-grid').html;
  const grid = rendered.match(/<div id="deck-grid-lines"[^>]*>(.*?)<\/div>/s)?.[1];
  assert.ok(grid, 'Expected the shared Warp grid on the enlarged waveform');
  const lines = [...grid.matchAll(/<i class="deck-beat\s*([^\"]*)" style="--x:([^%]+)%"><\/i>/g)];
  assert.ok(lines.length >= 9);
  lines.forEach((line, index) => assert.equal(line[1].includes('major'), index % 4 === 0, `Beat ${index + 1}`));
  const styles = fixture('studio.css');
  assert.match(styles, /\.deck-beat\s*\{[^}]*border-left:\s*1px solid #fff(?:fff)?\s*;/i);
  assert.match(styles, /\.deck-beat\.major\s*\{[^}]*border-color:\s*#(?:f00|ff0000)\s*;/i);
});

test('Restoration contains no extra panels beneath the RX workbench', () => {
  const html = renderWorkspace('restoration').html;
  for (const id of ['repair-map', 'sample-pencil', 'event-notes']) {
    assert.ok(!html.includes(`data-panel-id="${id}"`), `Unexpected extra panel ${id}`);
  }
  for (const marker of ['rx-tool-strip', 'rx-bottom', 'rx-history', 'rx-module-list']) {
    assert.ok(html.includes(`class="${marker}`), `Missing workbench component ${marker}`);
  }
});

test('Restoration provides an evidenced, clearly synthetic RX workbench', () => {
  const rendered = renderWorkspace('restoration').html;
  for (const text of ['Repair', 'Utility', 'Measurements', 'Spectral De-noise', 'Wow & Flutter', 'Channel Azimuth', 'Waveform Statistics', 'De-click', 'Mouth De-click', 'Historial', 'Espectrograma', 'Selección', 'sin audio']) {
    assert.ok(rendered.includes(text), `Missing workbench element ${text}`);
  }
  for (const attr of ['data-rx-module=', 'data-rx-preview', 'data-rx-render', 'data-rx-history', 'data-rx-selection']) assert.ok(rendered.includes(attr), `Missing ${attr}`);
  assert.match(rendered, /RX 11/);
  assert.match(rendered, /no verificad/i);
});

test('Restoration module opens an accessible floating dialog and restores focus on close', () => {
  const view = renderWorkspace('restoration');
  assert.match(view.html, /<dialog[^>]*data-rx-dialog[^>]*aria-labelledby="rx-dialog-title"/);
  assert.match(view.html, /data-rx-dialog-close/);
  const root = view.node('.rx-workbench');
  const dialog = view.node('[data-rx-dialog]');
  let focused = false;
  const module = { dataset: { rxModule: 'Interpolate' }, focus() { focused = true; } };
  root.fire('click', { target: { closest: query => query === '[data-rx-module]' ? module : null } });
  assert.equal(dialog.open, true);
  assert.match(view.node('[data-rx-dialog-controls]').innerHTML, /Quality \(samples\)/);
  root.fire('click', { target: { closest: query => query === '[data-rx-dialog-close]' ? {} : null } });
  assert.equal(dialog.open, false);
  assert.equal(focused, true);
  const unverified = { dataset: { rxModule: 'Module Chain' }, focus() { focused = true; } };
  root.fire('click', { target: { closest: query => query === '[data-rx-module]' ? unverified : null } });
  assert.match(view.node('[data-rx-dialog-controls]').innerHTML, /Controles específicos no verificados/);
  focused = false;
  dialog.fire('cancel', { preventDefault() {} });
  assert.equal(dialog.open, false);
  assert.equal(focused, true);
});

test('RX observed De-click and De-crackle panels expose their captured controls', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['De-click', ['Algorithm', 'Multi-band (random clicks)', 'Sensitivity', '0.7', 'Frequency skew', 'Click widening [ms]', 'Output clicks only']],
    ['De-crackle', ['Quality', 'High', 'Strength', '5.0', 'Amplitude skew', 'Output crackle only']],
  ]) {
    root.fire('click', { target: { closest: query => query === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /disabled/);
  }
});

test('Restoration module, preview and simulated render update visible state', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  const target = (selector, props = {}) => ({ closest: (query) => query === selector ? { dataset: props } : null });
  root.fire('click', { target: target('[data-rx-module]', { rxModule: 'Interpolate' }) });
  assert.match(view.node('[data-rx-controls]').innerHTML, /Quality \(samples\)/);
  root.fire('click', { target: target('[data-rx-preview]') });
  assert.equal(view.node('[data-rx-preview]').attributes['aria-pressed'], 'true');
  assert.match(view.node('[data-rx-status]').textContent, /sin audio/);
  root.fire('click', { target: target('[data-rx-render]') });
  assert.match(view.node('[data-rx-status]').textContent, /renderizado simulado/);
  view.go('warp');
  assert.match(view.go('restoration'), /Interpolate · renderizado simulado/);
});

test('Restoration prioritizes the workbench with accessible orientation and layout feedback', () => {
  const rendered = renderWorkspace('restoration').html;
  assert.doesNotMatch(rendered, /class="page-head"|class="layout-toolbar"/);
  assert.match(rendered, /<h1 id="restoration" tabindex="-1" class="visually-hidden">Restauración<\/h1>/);
  assert.match(rendered, /id="layout-status"[^>]*role="status"[^>]*aria-live="polite"/);
});

test('Restoration workbench starts full width', () => {
  const rendered = renderWorkspace('restoration').html;
  assert.match(rendered, /class="panel rx-workbench"[^>]*data-default-span="12"/);
  assert.match(rendered, /class="rx-head panel-head"/);
  assert.match(fixture('app.js'), /span:\s*Number\(item\.dataset\.defaultSpan\)\s*\|\|/,
    'Panel layout defaults must honor the workbench width before persisted user preferences');
});

test('Restoration follows the marked RX editor hierarchy', () => {
  const html = renderWorkspace('restoration').html;
  for (const marker of ['rx-overview', 'rx-spectrogram', 'rx-time-ruler', 'rx-tool-strip', 'rx-bottom', 'rx-meters', 'rx-sidebar', 'rx-history']) {
    assert.ok(html.includes(`class="${marker}`), `Missing ${marker}`);
  }
  assert.match(html, /rx-overview[\s\S]*rx-spectrogram[\s\S]*rx-time-ruler[\s\S]*rx-tool-strip[\s\S]*rx-bottom[\s\S]*rx-sidebar[\s\S]*rx-history/);
  assert.match(html, /aria-label="Espectrograma estéreo sintético"/);
  assert.match(html, /rx-frequency[\s\S]*20 kHz/);
  assert.match(fixture('studio.css'), /\.rx-module-list\s*\{[^}]*grid-template-columns:\s*1fr\s*;/);
});

test('RX footer exposes the observed toolbar, transport, meters and selection readouts', () => {
  const html = renderWorkspace('restoration').html;
  for (const label of ['Instant process', 'De-click', 'h:m:s.ms', 'Start', 'End', 'Length', 'Low', 'High', 'Range', 'Cursor', 'Sel', 'View', '44100 Hz']) {
    assert.ok(html.includes(label), `Missing observed RX label ${label}`);
  }
  for (const marker of ['rx-tool-zoom', 'rx-tool-selection', 'rx-tool-process', 'rx-transport-buttons', 'rx-selection-table']) {
    assert.ok(html.includes(marker), `Missing observed RX group ${marker}`);
  }
  const styles = fixture('studio.css');
  assert.match(styles, /\.rx-spectrogram\s*\{[^}]*height:\s*clamp\([^;]*100vh/);
});

test('Restoration reclaims removed-panel space without changing the narrow layout', () => {
  const styles = fixture('studio.css');
  assert.match(styles, /@media\s*\(min-width:\s*851px\)\s*\{\s*\[data-editor-step="restoration"\]\s+\.rx-spectrogram\s*\{\s*height:\s*clamp\(7rem,\s*calc\(100vh\s*-\s*25\.5rem\),\s*38rem\);\s*\}\s*\}/,
    'Desktop Restoration should allocate reclaimed vertical space to the spectrogram only');
});

test('RX spectral panels present observed controls without enabling audio processing', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  const open = name => root.fire('click', { target: { closest: query => query === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
  open('Spectral De-noise');
  let html = view.node('[data-rx-dialog-controls]').innerHTML;
  for (const label of ['Learn', 'Adaptive mode', 'Noise profile', 'Residual noise', 'Threshold', '-3.4', 'Reduction', '8.1', 'Artifact control', 'Reduction curve', 'Output noise only']) assert.ok(html.includes(label), label);
  assert.match(html, /disabled/);
  open('Spectral Repair');
  html = view.node('[data-rx-dialog-controls]').innerHTML;
  for (const label of ['Attenuate', 'Replace', 'Pattern', 'Partials + Noise', 'Bands', '512', 'Multi-resolution', 'Surrounding region length', 'Before/after weighting', 'Harmonic sensitivity', 'Test harmonic sensitivity']) assert.ok(html.includes(label), label);
  assert.match(html, /disabled/);
  root.fire('click', { target: { closest: query => query === '[data-rx-repair-mode]' ? { dataset: { rxRepairMode: 'Pattern' } } : null } });
  assert.match(view.node('[data-rx-dialog-controls]').innerHTML, /Pattern search range/);
  for (const [mode, labels] of [['Attenuate', ['Strength', 'Direction of interpolation', '128']], ['Replace', ['Before/after weighting', '512']], ['Partials + Noise', ['Harmonic sensitivity', 'Test harmonic sensitivity']]]) {
    root.fire('click', { target: { closest: query => query === '[data-rx-repair-mode]' ? { dataset: { rxRepairMode: mode } } : null } });
    html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${mode}: ${label}`);
    assert.ok(html.includes(`data-rx-repair-mode="${mode}" aria-pressed="true"`));
  }
});

test('RX newly observed panels show captured controls as non-processing illustrations', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['Spectral Recovery', ['Learn', 'Spectral patching', 'Low frequency gain', 'High frequency gain', '21.5332', '7622.754']],
    ['Voice De-noise', ['Learn', 'Threshold [dB]', '-4.5', 'Reduction [dB]', '0.8', 'Adaptive mode', 'Optimize for:', 'Dialogue', 'Music', 'Surgical', 'Gentle']],
    ['Wow & Flutter', ['Wow rate:', 'Fast', 'Medium', 'Slow', 'Sensitivity', '5', 'Center global pitch to', '440', 'Display wow']],
    ['Channel Azimuth', ['Delay', 'Left', 'Right', 'samples', 'L [dB]', 'R [dB]', 'Adaptive azimuth alignment', 'Adaptive matching', 'Learn']],
  ]) {
    root.fire('click', { target: { closest: query => query === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /disabled/);
    assert.match(html, /sin audio/);
  }
});


test('RX priority panels reflect observed empty-session controls without audio', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['De-clip', ['Threshold [dB]', '-0.1', 'Quality', 'High', 'Makeup gain [dB]', '-1.0', 'Post-limiter', 'Suggest']],
    ['De-esser', ['Algorithm', 'Classic', 'Spectral', 'Threshold [dB]', '-6.0', 'Cutoff freq [Hz]', '2500', 'Fast', 'Slow', 'Spectral shaping [%]', 'Spectral tilt', 'Absolute', 'Output ess only']],
    ['De-hum', ['Adaptive mode', 'Filter type:', 'Dynamic', 'Static', 'Sensitivity', '6.5', 'Bands', '230', 'Filter Q', '1000', '650']],
    ['De-reverb', ['Input', 'Output', 'Boost / reduction', 'Reduction', '7.4', 'Reverb Profile', 'Low-mid', 'High-mid', 'Tail length [s]', 'Artifact smoothing', 'Enhance dry signal', 'Output reverb only']],
    ['Dither', ['New bit depth', '24', 'Noise shaping', 'None', 'Dither amount', 'Normal', 'Auto-blanking', 'When quantized', 'Limit noise peaks', 'Suppress harmonics', 'White TPDF dither', 'iZotope MBIT+']],
  ]) {
    root.fire('click', { target: { closest: query => query === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.match(html, /disabled/);
  }
});

test('RX five additional observed panels show captured controls without processing', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['De-plosive', ['Sensitivity', '7.0', 'Strength', '3.5', 'Frequency limit [Hz]', '120']],
    ['De-rustle', ['Reduction strength', '1.1', 'Ambience preservation [%]', '90', 'Separation algorithm', 'Advanced joint-channel']],
    ['De-wind', ['Reduction', '3.0', 'Crossover frequency [Hz]', '1000', 'Fundamental recovery', 'Artifact smoothing', '5.0']],
    ['Deconstruct', ['Tonal gain [dB]', 'Noisy gain [dB]', 'Transient gain [dB]', 'Tonal/noisy balance', 'Artifact smoothing', 'Separate transients']],
    ['Dialogue Isolate', ['Voice', 'Reverb', 'Noise', '0.0 dB', 'Sensitivity', '5.0', 'Quality', 'Best / Offline', 'Expand']],
  ]) {
    root.fire('click', { target: { closest: query => query === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.match(html, /disabled/);
  }
});


test('RX newly observed panels and Dialogue Isolate crossover expansion', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  const open = name => root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
  for (const [name, labels] of [
    ['Dialogue Contour', ['In editor, select dialogue to be edited.', 'Pitch', 'Formant', 'Variation', 'Curve smoothing', 'Formant scaling']],
    ['Guitar De-noise', ['Amp', 'Squeak', 'Pick', 'Amp noise profile not learned', 'Resolution', 'Duration', 'Short', 'Long', 'Attack']],
  ]) {
    open(name);
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
  }
  open('Dialogue Isolate');
  assert.match(view.node('[data-rx-dialog-controls]').innerHTML, /data-rx-dialogue-expand[^>]*aria-expanded="false"/);
  root.fire('click', {target: {closest: q => q === '[data-rx-dialogue-expand]' ? {} : null}});
  let html = view.node('[data-rx-dialog-controls]').innerHTML;
  for (const label of ['Low', 'Low Mid', 'High Mid', 'High', '300', '2500', '8000']) assert.ok(html.includes(label), label);
  assert.match(html, /aria-expanded="true"/);
  root.fire('click', {target: {closest: q => q === '[data-rx-dialogue-expand]' ? {} : null}});
  html = view.node('[data-rx-dialog-controls]').innerHTML;
  assert.match(html, /aria-expanded="false"/);
  assert.doesNotMatch(html, /Crossover 1/);
});

test('RX Music Rebalance and Ambience Match reproduce observed empty-session panels safely', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  const open = name => root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
  for (const [name, labels] of [
    ['Music Rebalance', ['Vocal', 'Bass', 'Drums', 'Other', '-2.0 dB', 'Sensitivity', 'Quality', 'Best', 'Stem split']],
    ['Ambience Match', ['Learn', 'Ambience threshold [dB]', '-12', 'Ambience type:', 'Static', 'Complex', 'Movement', '10.0', 'Randomness', 'Gain [dB]', 'Output ambience only', "Click the Learn button to capture the selected audio&#39;s ambience"]],
  ]) {
    open(name);
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<select(?![^>]*disabled)/);
  }
});

test('RX four observed repair panels reproduce empty-session controls safely', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['Breath Control', ['Gain', 'Target', 'Target level [dBFS]', '-30.0', 'Sensitivity', '60.0', 'Output breaths only']],
    ['Center Extract', ['Keep center', 'Keep sides', 'Algorithm', 'Reduction strength', '1.0', 'Artifact smoothing', '5.0', 'Dry mix [%]']],
    ['De-bleed', ['Select bleed source track:', 'Active track:', 'Bleed profile:', 'Learn', 'Track bleed relationship has not been learned', 'Reduction strength', 'Artifact smoothing']],
    ['Mouth De-click', ['Sensitivity', '3.0', 'Frequency skew', '0.8', 'LF', 'HF', 'Click widening [ms]', '5.0', 'Output clicks only']],
  ]) {
    root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<select(?![^>]*disabled)/);
  }
});

test('RX Interpolate, Gain and Normalize show observed safe single-slider panels', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, label, value, preview] of [
    ['Interpolate', 'Quality', '200', false],
    ['Gain', 'Gain [dB]', '0.20', true],
    ['Normalize', 'Target peak level [dBFS]', '-0.01', false],
  ]) {
    root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const expected of [label, value, 'Compare', 'Render', 'sin audio']) assert.ok(html.includes(expected), `${name}: ${expected}`);
    assert.equal(html.includes('>Preview<'), preview, `${name}: preview`);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
  }
});

test('RX Fade, Resample and Phase show observed empty-session controls safely', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['Fade', ['Fade in', 'Fade out', 'Log', 'Linear', 'Cosine', 'Equal Pwr', 'Compare', 'Render']],
    ['Resample', ['New sampling rate', '48000', 'Change tag only', 'Filter steepness', '32.0', 'Cutoff shift', '0.96', 'Pre-ringing', '1.00', 'Post-limiter', '&quot;Ideal&quot; filter', 'iZotope SRC', 'Aliasing', 'Render']],
    ['Channel Phase', ['Suggest', 'Adaptive phase rotation', 'Left rotation [°]', 'Right rotation [°]', '+90', 'Preview', 'Bypass', 'Compare', 'Render']],
  ]) {
    root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<select(?![^>]*disabled)/);
  }
});

test('RX Leveler and Loudness Optimize show observed empty-session controls safely', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['Leveler', ['Total RMS', 'Max RMS', 'Min RMS', 'Optimize for:', 'Dialogue', 'Music', 'Target level', '-28.0', 'Responsiveness', '2.0', 'Preserve dynamics', '50', 'Ess reduction [dB]', '5.2', 'Breath control [dB]', '-16.0', 'Compare', 'Set Clip Gain']],
    ['Loudness Optimize', ['Measured', 'Integrated LUFS', 'Boost [dB]', '0.0', 'Threshold [dBFS]', '-8.3', 'Ratio', '4.0:1', 'Speed [ms]', '120', 'Learn', 'Preview', 'Bypass', 'Compare', 'Render']],
  ]) {
    root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<select(?![^>]*disabled)/);
  }
});

test('RX Mixing and Loudness Control show observed empty-session controls safely', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['Channel Mix', ['Left output mix', 'Right output mix', 'L [%]', 'R [%]', '-9', '100', 'Preview', 'Bypass', 'Compare', 'Render']],
    ['Loudness', ['Target', 'True peak [dBTP]', '0.0', 'Integrated [LKFS]', '-8.2', 'Short-term [LKFS]', '-18.0', 'Tolerance [LU]', '2.0', 'Program loudness gate', 'Measurement', 'Momentary', 'LRA', 'Compare', 'Render']],
  ]) {
    root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<select(?![^>]*disabled)/);
  }
});

test('RX Signal Generator and Time & Pitch show observed empty-session controls safely', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['Signal Generator', ['Silence', 'Tones', 'Noise', 'DC offset [%]', 'Pasting mode:', 'Replace', 'Insert', 'Mix', 'Modulate', 'Duration [s]:', '5.0', 'Preview', 'Bypass', 'Compare', 'Render']],
    ['Time & Pitch', ['Stretch ratio [%]', '99.9', 'From BPM', '134.87', 'To BPM', '135.00', 'Pitch shift [semitones]', '0.0', 'Algorithm', 'Radius (best quality)', 'Advanced settings', 'Compare', 'Render']],
  ]) {
    root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<select(?![^>]*disabled)/);
  }
});

test('RX EQ and variable utilities show observed empty-session controls safely', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['EQ', ['Analog', 'Digital', 'Frequency precision', '12 Hz', 'Band 1', 'Band 6', 'Low Shelf', 'Bell', 'High Shelf', '101 Hz', '0.2 dB', '1.4', 'Preview', 'Render']],
    ['EQ Match', ['Learn', 'Amount [%]', '100', 'Compare', 'Render']],
    ['Streaming Preview', ['Playback loudness', '-14 LUFS', 'Codec', 'OGG', 'Quality', '96 kbps', 'Apply positive gain', 'Compare', 'Render']],
    ['Pitch Contour/Variable Pitch', ['In editor, select audio to be edited.', 'Curve smoothing', '0.0', 'Reset curve', 'Preserve time', 'Pitch coherence', 'Transient sensitivity', 'Compare', 'Render']],
    ['Variable Time', ['In editor, select audio to be edited.', 'Curve smoothing', '2.8', 'Reset curve', 'Pitch coherence', 'Transient sensitivity', 'Compare', 'Render']],
  ]) {
    root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<select(?![^>]*disabled)/);
  }
});

test('RX measurements reproduce observed empty-session windows without processing', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  for (const [name, labels] of [
    ['Markers and Regions', ['Search', 'Name', 'Start', 'End', 'Length', 'Comment', 'Add', 'Remove selected', 'Export Marker File', 'Import Marker File']],
    ['Spectrum Analyzer', ['Start', 'End', '00:00:00.000', '50', '100', '1k', '10k', 'Hz', 'dB']],
    ['Waveform Statistics', ['Mono', 'True peak level', 'Sample peak level', 'Max. RMS level', 'Min. RMS level', 'Total RMS level', 'Possibly clipped samples', 'DC offset', 'Max. momentary loudness', 'Max. short-term loudness', 'Integrated loudness', 'Loudness range (LRA)', 'Make a selection to compute statistics']],
  ]) {
    root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: name }, focus() {} } : null } });
    const html = view.node('[data-rx-dialog-controls]').innerHTML;
    for (const label of labels) assert.ok(html.includes(label), `${name}: ${label}`);
    assert.match(html, /sin audio/);
    assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
    assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
  }
});

test('RX plug-in shows the observed AUFilter example without active processing controls', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: 'Plug-in' }, focus() {} } : null } });
  const html = view.node('[data-rx-dialog-controls]').innerHTML;
  for (const label of ['Select plug-in', 'AUFilter', 'Filtro', '20 dB', '0 dB', '6 Hz', '21,8 k', 'finished loading', 'Preview', 'Bypass', 'Compare', 'Render']) assert.ok(html.includes(label), label);
  assert.match(html, /sin audio/);
  assert.match(html, /ejemplo/i);
  assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
  assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
});

test('RX Find Similar illustrates the synthetic-selection dialog without searching', () => {
  const view = renderWorkspace('restoration');
  const root = view.node('.rx-workbench');
  root.fire('click', { target: { closest: q => q === '[data-rx-module]' ? { dataset: { rxModule: 'Find Similar' }, focus() {} } : null } });
  const html = view.node('[data-rx-dialog-controls]').innerHTML;
  for (const label of ['Similarity', '0,5', 'Find previous', 'Find next', 'Find all', 'Add Markers']) assert.ok(html.includes(label), label);
  assert.match(html, /sintética/);
  assert.doesNotMatch(html, /<button(?![^>]*disabled)/);
  assert.doesNotMatch(html, /<input(?![^>]*disabled)/);
});
