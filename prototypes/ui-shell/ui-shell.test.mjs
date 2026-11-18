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

test('the local shell opens Library and links all six workspaces', () => {
  assert.match(html, /<title>Cross Music Editor<\/title>/, 'Expected the document title to identify the editor');
  const links = [...html.matchAll(/href="#([\w-]+)" data-workspace(?: aria-current="page")?>([^<]*(?:<[^>]+>[^<]*)*?)<\/a>/g)];
  assert.deepEqual(links.map((link) => link[1]), [
    'library', 'dj-preparation', 'restoration', 'warp', 'sample-repair', 'analysis',
  ]);
  assert.match(html, /href="#library" data-workspace aria-current="page"/,
    'Expected Library to be the default workspace link');
  assert.match(html, /<main id="workspace" tabindex="-1">/);
  assert.match(html, /synthetic demo/i);
});

test('the prototype loads only adjacent classic scripts and a local stylesheet', () => {
  const scripts = [...html.matchAll(/<script\b([^>]*)>/g)].map((match) => match[1]);
  assert.deepEqual(scripts, [' defer src="model.js"', ' defer src="app.js"'],
    'Expected ordered classic scripts suitable for direct file loading');
  const targets = [...html.matchAll(/\b(?:src|href)="([^"]+)"/g)].map((match) => match[1]);
  assert.ok(targets.includes('studio.css'));
  assert.ok(targets.every((target) => /^#[a-z-]+$|^[a-z-]+\.(?:js|css)$/.test(target)));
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
  function node(selector) {
    if (!nodes.has(selector)) {
      const events = new Map();
      nodes.set(selector, {
        innerHTML: '', textContent: '',
        classList: { toggle() {} },
        style: { setProperty() {} },
        setAttribute() {},
        focus() {},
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
    window: { addEventListener: (type, handler) => windowEvents.set(type, handler), scrollTo() {} },
    cancelAnimationFrame() {},
  });
  return {
    html: node('main').innerHTML,
    node,
    go(next) {
      location.hash = `#${next}`;
      windowEvents.get('hashchange')?.();
      return node('main').innerHTML;
    },
  };
}

test('each workspace uses the shared header to identify its own collection, track, or source fixture', () => {
  const sources = {
    library: 'Night Transit Session',
    'dj-preparation': 'Night Transit',
    restoration: 'Vinyl Transfer',
    warp: 'Night Transit Arrangement',
    'sample-repair': 'Synthetic Impulse',
    analysis: 'Master Comparison',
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
  assert.match(rendered, /role="group" aria-label="Playlists"/, 'Expected a labelled playlist browser');
  assert.match(rendered, /<button[^>]+data-playlist="all"[^>]+aria-pressed="true"/);
  assert.match(rendered, /<nav aria-label="Library collection">/, 'Expected dedicated Library collection navigation');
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
  assert.match(node('#listening-status').textContent, /Low Current.*1 track.*Opening set/);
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
  assert.match(html, /<main id="workspace"[\s\S]*?<\/main>\s*<aside id="listening-desk"/);
  assert.match(css, /\.studio:has\(> \.listening-desk\[data-layout="expanded"\]\)\s*\{[^}]*grid-template-columns:\s*minmax\(0, 1fr\) minmax\(/);
  assert.match(css, /\.library-grid\s*\{[^}]*display:\s*grid[^}]*grid-template-columns:\s*minmax\([^)]*\) minmax\(0, 1fr\)/);
  assert.match(css, /\.album-sleeves\s*\{[^}]*grid-template-columns:\s*repeat\(auto-fit,/);
});

test('the narrow Library heading links to the focusable listening desk without rebuilding Library', () => {
  const { html: rendered, node, go } = renderWorkspace('library');
  const css = fixture('studio.css');
  const header = rendered.match(/<header class="page-head">[\s\S]*?<\/header>/)?.[0] ?? '';
  assert.match(header, /href="#listening-desk">Go to Now Playing<\/a>/, 'Expected the jump beside the Library heading');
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

test('bare and unrecognized routes open Library and expose the shared demo disclaimer', () => {
  for (const route of ['', 'unknown']) {
    assert.match(renderWorkspace(route).html, /<h1 id="library"/,
      'Expected unrecognized or empty hash to open Library');
  }
  assert.match(html, /<h2[^>]*>Now Playing<\/h2>/);
  assert.match(html, /Demo[^<]*[Nn]o playback/);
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
  assert.match(node('#track-rows').innerHTML, /No matching tracks/);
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
