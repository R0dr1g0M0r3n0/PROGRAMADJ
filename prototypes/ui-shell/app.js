(() => {
  'use strict';

  const { transport, filterTracks, samples, warp } = globalThis.CrossMusicDemo;
  const main = document.querySelector('main');
  const nav = [...document.querySelectorAll('[data-workspace]')];
  const treeLinks = [...document.querySelectorAll('[data-tree-workspace]')];
  const footer = document.querySelector('#footer-context');
  const desk = document.querySelector('#listening-desk');
  const shell = document.querySelector('.ide-shell');
  const inspectorContent = document.querySelector('#inspector-panel .inspector-content');
  const defaultInspectorMarkup = inspectorContent.innerHTML;
  const $ = (selector, root = main) => root.querySelector(selector);
  const $$ = (selector, root = main) => [...root.querySelectorAll(selector)];

  const icons = {
    'source-check': 'M4 12l5 5L20 6M4 4h16v16H4z',
    'hot-cues-grid': 'M4 4h16v16H4Zm5 0v16m6-16v16M4 9h16M4 15h16',
    tags: 'M4 5h9l7 7-8 8-8-8zM9 10h.01',
    library: 'M4 4h4v16H4zM10 4h4v16h-4zM16 5l3-.8 4 15-3 .8Z',
    'dj-preparation': 'M3 12h3l3-7 4 14 4-10 2 3h2',
    restoration: 'M3 13h4l3 5 4-13 3 8h4M4 20h16',
    warp: 'M4 4v16m16-16v16M4 17l5-8 6 5 5-7',
    'sample-repair': 'M3 18h4l11-11-4-4L3 14zM12 5l4 4m-4 10h9',
    analysis: 'M4 20V11m5 9V6m6 14V3m5 17V9',
    play: 'M8 5l12 7-12 7Z',
    pause: 'M9 5v14m6-14v14',
    restart: 'M5 5v14m14-14L8 12l11 7Z',
    loop: 'M17 2l4 4-4 4M3 11V8a2 2 0 012-2h16M7 22l-4-4 4-4m14-1v3a2 2 0 01-2 2H3',
    grid: 'M4 4h16v16H4Zm5 0v16m6-16v16M4 9h16M4 15h16',
    minus: 'M5 12h14', plus: 'M5 12h14m-7-7v14',
    search: 'M15.5 15.5 21 21M17 10.5a6.5 6.5 0 11-13 0 6.5 6.5 0 0113 0Z',
  };
  function icon(name) {
    return `<svg class="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="${icons[name]}"/></svg>`;
  }
  nav.forEach((link) => {
    $('.nav-icon', link).innerHTML = icon(link.hash.slice(1));
  });

  const albums = {
    transit: {
      name: 'Night Transit', artist: 'Mara Vale', year: 2024, code: 'NT / 01',
      art: `<rect width="120" height="120" fill="#143e36"/><circle cx="85" cy="44" r="26" fill="#afd7a7"/>
        <path d="M0 80 46 34l15 12 59 74H0Z" fill="#0c2525"/>
        <path d="M2 112 55 59l52 61M17 120l39-50 33 50M38 120l19-36 13 36" fill="none" stroke="#6ee5b9" stroke-width="2"/>
        <path d="M8 17h46M8 22h27" stroke="#afd7a7" stroke-width="2"/>`,
    },
    submerged: {
      name: 'Submerged Lines', artist: 'Static Palm', year: 2023, code: 'SL / 02',
      art: `<rect width="120" height="120" fill="#192749"/>
        <path d="M18 18h84v84H18Z" fill="#244d72" stroke="#a0cbe3"/>
        <path d="M18 51q20-26 42 0t42 0M18 60q20-26 42 0t42 0M18 69q20-26 42 0t42 0M18 78q20-26 42 0t42 0M18 87q20-26 42 0t42 0" fill="none" stroke="#8bd0dc" stroke-width="2"/>
        <path d="M65 18v84M73 18v84M81 18v84" stroke="#192749" opacity=".6"/>
        <circle cx="31" cy="31" r="3" fill="#e6f2bc"/>`,
    },
    glass: {
      name: 'Glass Archive', artist: 'Fallow System', year: 2022, code: 'GA / 03',
      art: `<rect width="120" height="120" fill="#ecc982"/>
        <path d="M13 110 34 40l33 16-10 40ZM34 40l49-26-16 42Z" fill="#17292e"/>
        <path d="M57 96 67 56l37-14-8 54-38 15Z" fill="#ad553f"/>
        <path d="M34 40l23 56 47-54M67 56l16-42 21 28M13 110l44-14 1 15" fill="none" stroke="#fff1c2"/>
        <path d="M10 19h36M10 25h22M92 110h18" stroke="#241b18" stroke-width="2"/>`,
    },
    boundary: {
      name: 'Boundary Conditions', artist: 'Inland Relay', year: 2025, code: 'BC / 04',
      art: `<rect width="120" height="120" fill="#38293f"/>
        <path d="M0 0h120v38H0Z" fill="#bea7c4"/>
        <path d="M60 25c22 9 44 26 43 54s-26 28-43 35c-17-7-42-7-43-35S38 34 60 25Z" fill="#6d4c73" stroke="#efcbd6" stroke-width="2"/>
        <path d="M60 37c25 18 33 36 28 47-5 12-20 12-28 19-8-7-23-7-28-19-5-11 3-29 28-47ZM60 52c20 14 16 28 0 37-16-9-20-23 0-37Z" fill="none" stroke="#efcbd6" stroke-width="2"/>
        <path d="M8 12h23M8 18h14m76 0h14" stroke="#38293f" stroke-width="2"/>`,
    },
  };
  const tracks = [
    { title: 'Night Transit', artist: 'Mara Vale', key: '8A', bpm: 128, duration: 228, type: 'Deep House', seed: 3, album: 'transit' },
    { title: 'Low Current', artist: 'Static Palm', key: '9A', bpm: 124, duration: 252, type: 'Dub Techno', seed: 12, album: 'submerged' },
    { title: 'Glass Recall', artist: 'Fallow System', key: '7A', bpm: 132, duration: 216, type: 'Breaks', seed: 22, album: 'glass' },
    { title: 'After the Signal', artist: 'Mara Vale', key: '8B', bpm: 126, duration: 244, type: 'Deep House', seed: 31, album: 'transit' },
    { title: 'Silver Boundary', artist: 'Inland Relay', key: '6A', bpm: 130, duration: 232, type: 'Techno', seed: 42, album: 'boundary' },
  ];
  const sourceFolders = [
    { id: 'all', name: 'Música', path: 'Música' },
    { id: 'house', name: 'House', path: 'Música/House' },
    { id: 'techno', name: 'Techno', path: 'Música/Techno' },
    { id: 'breaks', name: 'Breaks', path: 'Música/Breaks' },
  ];
  const sourceFiles = [
    { id: 'night-transit', folderId: 'house', trackIndex: 0, condition: 'Healthy', evidence: 'Archivo de prueba: el perfil PCM ilustrativo es internamente coherente.' },
    { id: 'low-current', folderId: 'techno', trackIndex: 1, condition: 'Review', evidence: 'Archivo de prueba: la posible procedencia no se ha podido determinar.' },
    { id: 'glass-recall', folderId: 'breaks', trackIndex: 2, condition: 'Poor', evidence: 'Archivo de prueba: la advertencia de tasa de bits baja es solo ilustrativa.' },
    { id: 'after-the-signal', folderId: 'house', trackIndex: 3, condition: 'Review', evidence: 'Archivo de prueba: el historial del origen no está disponible en esta maqueta.' },
    { id: 'silver-boundary', folderId: 'techno', trackIndex: 4, condition: 'Healthy', evidence: 'Archivo de prueba: no hay indicadores de advertencia sintéticos.' },
  ];
  const sourceQualityStates = {
    Healthy: { id: 'healthy', icon: '✓' },
    Review: { id: 'review', icon: '!' },
    Poor: { id: 'poor', icon: '×' },
  };
  const sourceQualityLabels = { Healthy: 'Correcto', Review: 'Revisar', Poor: 'Deficiente' };
  let sourceFolderId = 'all';
  let sourceFileId = sourceFiles[0].id;
  let sourceFileQuery = '';
  let sourceInspectorTab = 'library';
  let sourcePreviewFileId = '';
  let sourcePreviewPlaying = false;
  let sourcePreviewPosition = 0;
  let sourceViewMode = 'spek';
  let fakinQuery = '';
  let fakinCondition = 'all';
  let fakinPlaying = false;
  const fakinThumb = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M7 10v11H3V10h4Zm2 10V10l4-8c2 0 2.5 1.5 2 3l-1 4h5c1.5 0 2 1 1.5 2.5l-2 7c-.3 1-1 1.5-2 1.5H9Z"/></svg>';
  const fakinInitialColumnWidths = [90, 190, 210, 250, 175, 250, 110, 110, 280, 105, 100, 110, 95, 100, 110, 280, 150, 115, 170, 140, 120, 110, 150, 150, 120, 120, 120, 90, 120, 160, 90, 120, 120, 90];
  const fakinColumnWidths = [...fakinInitialColumnWidths];
  let fakinResizeDrag = null;
  const fakinColumns = [
    'Estado', 'Artista', 'Título', 'Nombre del archivo',
    'Álbum', 'Ruta', 'Frecuencia de muestreo', 'Bits por muestra',
    'Nombre de archivo y ruta de ac...', 'Duración', 'Tamaño', 'Fecha',
    'Silencio', 'Recorte', 'Recorte máx.', 'Comentarios',
    'Tasa de bits / Bit...', 'Duración r...', 'Tasa de bits real / Bitrat...', 'Extensión de arc...',
    'Género', 'Frecuencia', 'ReplayGain (Canci...', 'ReplayGain (Alb...',
    'Channelmo...', 'Conductor', 'Compositor', 'Año',
    'Número de pi...', 'Artista de un ál...', 'vbr', 'Vendor',
    'Image co...', 'BPM',
  ];
  const playlists = [
    { id: 'all', name: 'Todas las pistas', items: tracks },
    { id: 'opening', name: 'Sesión de apertura', items: [tracks[0], tracks[1], tracks[3]] },
    { id: 'late', name: 'Sesión nocturna', items: [tracks[2], tracks[0], tracks[4]] },
  ];
  let trackIndex = 0;
  const track = () => tracks[trackIndex];
  const cues = [
    { letter: 'A', label: 'Entrada de mezcla', fraction: 0, tint: 'jade' },
    { letter: 'B', label: 'Entrada del bajo', fraction: 30 / 228, tint: 'sky' },
    { letter: 'C', label: 'Desglose', fraction: 90 / 228, tint: 'lilac' },
    { letter: 'D', label: 'Caída', fraction: 120 / 228, tint: 'gold' },
    { letter: 'E', label: 'Salida de mezcla', fraction: 180 / 228, tint: 'rose' },
  ];
  const deckCues = [...cues.map((cue) => ({ ...cue, seconds: cue.fraction * 228 })),
    ...['F', 'G', 'H'].map((letter) => ({ letter, label: 'Sin asignar', seconds: null, tint: 'sky' }))];
  let selectedDeckCue = 0;
  const phrases = [
    [0, 'Intro', 'jade'], [30, 'Ritmo', 'sky'], [90, 'Desglose', 'lilac'],
    [120, 'Caída', 'gold'], [180, 'Cierre', 'rose'],
  ];
  const issues = [
    { name: 'Clic de entrada', time: 4.28, kind: 'Clic', start: 12, description: 'Un impulso breve sobre un ruido rítmico de bajo nivel.' },
    { name: 'Zumbido tonal', time: 12.64, kind: 'Zumbido', start: 29, description: 'Una banda estrecha de baja frecuencia bajo la introducción.' },
    { name: 'Grupo de transitorios', time: 28.91, kind: 'Clics', start: 65, description: 'Tres impulsos cerca de un transitorio musical intenso.' },
  ];
  const clips = [
    { name: 'Referencia de bombo', left: 0, width: 100, points: [10, 36, 60, 83], color: 'sky' },
    { name: 'Night Transit', left: 12.5, width: 75, points: [9, 30, 57, 81], color: 'jade' },
    { name: 'Bucle de percusión', left: 25, width: 50, points: [12, 34, 67, 88], color: 'lilac' },
  ];
  const versions = [
    { name: 'Referencia', integrated: '−12.8', peak: '−1.4', range: '5.2', crest: '12.0', bars: [13, 23, 34, 39, 42, 57, 62, 70, 59, 52, 47, 35, 30, 29, 25, 17, 12, 9] },
    { name: 'Candidata A', integrated: '−10.2', peak: '−0.8', range: '4.6', crest: '10.6', bars: [16, 28, 40, 45, 50, 62, 73, 78, 69, 60, 54, 42, 33, 28, 25, 20, 15, 10] },
  ];

  const dj = { time: 67.5, zoom: 1, view: { start: 0, end: 228 }, cue: -1, loop: null, grid: true, running: false, frame: null };
  const library = { query: '', genre: '', playlist: playlists[0], album: '' };
  let queueSource = playlists[0];
  const restore = { issue: 0, preview: false, reviewed: new Set() };
  const arrangement = { clip: 1, marker: 1, offsets: clips.map(({ points }) => points.map(() => 0)) };
  const phraseEditor = globalThis.CrossMusicDemo.phrases.createEditor(tracks[0].duration, [
    { start: 0, type: 'INTRO' }, { start: 30, type: 'VERSE2' }, { start: 90, type: 'BRIDGE' },
    { start: 120, type: 'CHORUS' }, { start: 180, type: 'OUTRO' },
  ]);
  const gridEditor = warp.createGridEditor(clips[1].points, arrangement.offsets[1], tracks[0].duration);
  const sample = { index: 8, editor: samples.createEditor([-4, 8, 25, 37, 31, 16, -11, -35, 86, -47, -30, -1, 20, 33, 29, 12, -8]) };
  let analysisVersion = 0;
  let active = '';
  let selectedFinalVersion = 1;
  const finalTags = {
    0: { title: 'Night Transit', artist: 'Mara Vale', genre: 'Deep House', key: '8A', bpm: '128' },
    1: { title: 'Night Transit — versión final', artist: 'Mara Vale', genre: 'Deep House', key: '8A', bpm: '128' },
  };
  const layoutKey = (workspace) => `cross-music-editor:layout:${workspace}`;

  const zero = (value, length = 2) => String(value).padStart(length, '0');
  const time = (seconds, precise = false) => {
    const ticks = Math.floor(seconds * 100);
    return `${zero(Math.floor(ticks / 6000))}:${zero(Math.floor(ticks / 100) % 60)}${precise ? '.' + zero(ticks % 100) : ''}`;
  };
  const signed = (value) => value > 0 ? `+${value}` : value < 0 ? `−${Math.abs(value)}` : '0';
  const percentage = (value) => `${value.toFixed(3)}%`;
  const barTime = (seconds, bpm) => {
    const beats = Math.round(seconds * bpm / 60);
    return `${Math.floor(beats / 4) + 1}.${beats % 4 + 1}`;
  };

  function panel(title, note = '') {
    return `<header class="panel-head"><h2>${title}</h2>${note ? `<span>${note}</span>` : ''}</header>`;
  }

  function sleeve(album) {
    return `<svg class="record-art" viewBox="0 0 120 120" aria-hidden="true" focusable="false">${albums[album].art}</svg>`;
  }

  function renderListeningDesk(announce = false) {
    const item = track();
    const { name, items } = queueSource;
    const position = items.indexOf(item);
    const next = items.slice(position + 1);
    const count = `${next.length} ${next.length === 1 ? 'pista' : 'pistas'}`;
    $('#listening-track', desk).innerHTML = `${sleeve(item.album)}
      <div><strong>${item.title}</strong><span>${item.artist} · ${albums[item.album].name}</span>
      <small>${item.bpm} BPM / ${item.key} / ${time(item.duration)}</small></div>`;
    $('#queue-summary', desk).textContent = `${name} · ${count}`;
    $('#demo-queue', desk).innerHTML = next.length ? `
      ${position < 0 ? '<p>La pista seleccionada no está en esta cola. Se muestra el orden completo.</p>' : ''}
      <ol>${next.map((entry) => `
        <li><div class="order-entry">
          <span><strong>${entry.title}</strong><small>${entry.artist}</small></span>
          <time datetime="PT${entry.duration}S">${time(entry.duration)}</time>
        </div></li>`).join('')}</ol>` : '<p>No hay más pistas en esta selección.</p>';
    if (announce) {
      $('#listening-status', desk).textContent =
        `Pista seleccionada: ${item.title}. Cola de demostración: ${count} en ${name}.`;
    }
  }

  function page(id, title, description, { label, name, detail, item, specs = [] }, headingAction = '') {
    const heading = `<h1 id="${id}" tabindex="-1">${title}</h1><p class="intro">${description}</p>`;
    return `<header class="page-head">
      <div class="page-title">${headingAction ? `<div>${heading}</div>${headingAction}` : heading}</div>
      <div class="workspace-source">
        ${item ? sleeve(item.album) : `<span class="source-icon">${icon(id)}</span>`}
        <div class="source-identity">
          <span class="source-label">${label}</span><strong>${name}</strong><span>${detail}</span>
        </div>
        ${specs.length ? `<dl class="source-specs">${specs.map(([term, value]) =>
          `<div><dt>${term}</dt><dd>${value}</dd></div>`).join('')}</dl>` : ''}
      </div>
    </header>`;
  }

  // These deterministic envelopes are drawn shapes, not audio samples or analysis.
  function waveform({ from = 0, to = 1, seed = 3, size = 620, mode = 'color' } = {}) {
    const paths = [[], [], []];
    for (let i = 0; i < size; i += 1) {
      const t = from + i / (size - 1) * (to - from);
      const grain = Math.sin((t * 1937 + seed) * 71.137) * 45671.93;
      const noise = grain - Math.floor(grain);
      const beat = 1 - (t * 122 + seed / 100) % 1;
      const energy = t < .13 ? .52 : t < .40 ? .87 : t < .526 ? .40 : t < .79 ? 1 : .66;
      const envelope = energy * (0.13 + .42 * noise + .45 * beat ** 4) *
        (.76 + .24 * Math.abs(Math.sin(t * 39 + seed)));
      const x = (i * 1000 / (size - 1)).toFixed(2);
      const accent = Math.sin(t * 101 + seed) ** 2;
      paths.forEach((path, band) => {
        const weight = [1, .49 + accent * .18, .17 + (1 - accent) * .24][band];
        const a = 3 + 109 * envelope * weight;
        path.push(`M${x} ${(100 - a).toFixed(1)}v${(a * (1.87 + noise * .22)).toFixed(1)}`);
      });
    }
    const bands = mode === 'color' ? paths : [paths[0]];
    return `<svg class="wave-svg wave-${mode}" viewBox="0 0 1000 200" preserveAspectRatio="none" aria-hidden="true">${bands.map((path, i) => `<path class="wave-band band-${i}" d="${path.join('')}"/>`).join('')}</svg>`;
  }

  function djPage() {
    const item = track();
    return `${page('dj-preparation', 'Preparación de DJ', 'Define Hot Cues, comprueba las frases y ensaya la mezcla con la cuadrícula rítmica.', {
      label: 'Pista cargada', name: item.title, detail: `${item.artist} · ${item.type}`, item,
      specs: [['Tempo', `${item.bpm.toFixed(2)} BPM`], ['Tonalidad', item.key], ['Duración', time(item.duration)]],
    })}
      <div class="work-grid">
        <section class="panel deck" aria-labelledby="deck-title">
          <header class="panel-head deck-head"><div><h2 id="deck-title">Forma de onda</h2><span>Vista de frecuencias</span></div>
            <div class="inline-controls"><button id="toggle-grid" class="control" aria-pressed="${dj.grid}">${icon('grid')} Cuadrícula</button>
            <div class="zoom-group" role="group" aria-label="Zoom de la forma de onda">
              <button id="zoom-out" class="control icon-button" aria-label="Alejar">${icon('minus')}</button>
              <output id="zoom-level">${dj.zoom}×</output>
              <button id="zoom-in" class="control icon-button" aria-label="Acercar">${icon('plus')}</button>
            </div></div>
          </header>
          <div class="transport">
            <div class="inline-controls">
              <button id="restart" class="control icon-button" aria-label="Volver al inicio de la pista">${icon('restart')}</button>
              <button id="play-toggle" class="control primary" aria-label="Reproducir línea de tiempo de demostración">${icon('play')} <span>Reproducir</span></button>
              <button id="loop-toggle" class="control" aria-pressed="${Boolean(dj.loop)}">${icon('loop')} Bucle</button>
            </div>
            <div class="transport-clock"><span class="clock-label">Posición</span><output id="play-position" aria-live="off"></output><span id="bar-position"></span></div>
          </div>
          <div id="deck-stage" class="deck-stage"></div>
          <div class="deck-seek"><label for="seek">Buscar posición</label><input id="seek" type="range" min="0" max="${item.duration}" step="0.1"><span>${time(item.duration)}</span></div>
          <div class="overview" aria-label="Vista general de la pista completa"><div id="overview-window"></div>${waveform({ seed: item.seed, size: 385, mode: 'overview' })}</div>
        </section>
        <div class="inspector-stack">
          <section class="panel cue-panel" aria-label="Hot Cues">
            ${panel('Hot Cues', '05 marcadores')}
            <div class="cue-list">${cues.map((cue, i) => `
              <button class="cue-row" data-cue="${i}" aria-pressed="${dj.cue === i}">
                <span class="cue-letter ${cue.tint}">${cue.letter}</span>
                <span class="cue-name">${cue.label}<small>Compás ${barTime(cueSeconds(i), item.bpm)}</small></span>
                <span class="cue-time">${time(cueSeconds(i))}</span>
              </button>`).join('')}</div>
            <p class="panel-note">Selecciona un Hot Cue para mover el cursor de reproducción.</p>
          </section>
          <section class="panel mix-panel" aria-label="Cuadrícula y bucle">
            ${panel('Cuadrícula y bucle', '4 / 4')}
            <dl class="data-lines"><div><dt>Origen de la cuadrícula</dt><dd>1.1 <span>· 00:00</span></dd></div>
            <div><dt>Región del bucle</dt><dd id="loop-readout"></dd></div></dl>
            <div class="band-key"><span><i class="low"></i> Graves</span><span><i class="mid"></i> Medios</span><span><i class="high"></i> Agudos</span></div>
          </section>
        </div>
      </div>`;
  }

  function cueSeconds(index) {
    const beat = 60 / track().bpm;
    return Math.round(cues[index].fraction * track().duration / beat) * beat;
  }

  const viewPercent = (position, view) => (position - view.start) / (view.end - view.start) * 100;
  function drawDeck() {
    const item = track();
    const { view } = dj;
    const bar = 60 / item.bpm * 4;
    const stride = 16 / dj.zoom;
    const ticks = [];
    for (let i = Math.ceil(view.start / bar); i * bar < view.end; i += 1) {
      const major = i % stride === 0;
      const percent = viewPercent(i * bar, view);
      ticks.push({ i, major, percent });
    }
    const axis = ticks.filter(({ major, percent }) => major && percent < 97).map(({ i, percent }) =>
      `<span class="axis-tick" style="--x:${percentage(percent)}">${zero(i + 1)}</span>`).join('');
    const lines = ticks.map(({ major, percent }) =>
      `<i class="grid-line${major ? ' major' : ''}" style="--x:${percentage(percent)}"></i>`).join('');
    const segments = phrases.map(([, label, tint], index) => {
      const start = cueSeconds(index);
      const end = index + 1 < phrases.length ? cueSeconds(index + 1) : item.duration;
      const left = Math.max(0, viewPercent(start, view));
      const right = Math.min(100, viewPercent(end, view));
      if (right <= left) return '';
      return `<span class="phrase ${tint}" style="--x:${percentage(left)};--w:${percentage(right - left)}">${label}</span>`;
    }).join('');
    const flags = cues.map(({ letter, tint }, index) => {
      const percent = viewPercent(cueSeconds(index), view);
      return percent < 0 || percent > 99 ? '' :
        `<span class="cue-flag ${tint}" style="--x:${percentage(percent)}"><b>${letter}</b></span>`;
    }).join('');
    const stage = $('#deck-stage');
    stage.classList.toggle('grid-on', dj.grid);
    stage.innerHTML = `<div class="phrase-lane" aria-hidden="true">${segments}</div>
      <div class="ruler" aria-hidden="true">${axis}</div>
      <div id="dj-waveform" class="wave-plot" aria-hidden="true">
        <div class="grid-lines">${lines}</div><div class="centerline"></div>
        ${waveform({ from: view.start / item.duration, to: view.end / item.duration, seed: item.seed })}
        <div class="loop-shade" id="loop-shade" hidden></div>${flags}
        <div id="playhead" class="playhead"></div>
      </div>`;
    stage.setAttribute('aria-label', 'Forma de onda y cuadrícula rítmica de la pista');
    $('#dj-waveform').addEventListener('pointerdown', (event) => {
      if (event.button !== 0) return;
      const bounds = event.currentTarget.getBoundingClientRect();
      seekTo(view.start + (event.clientX - bounds.left) / bounds.width * (view.end - view.start));
      $('#seek').focus();
    });
    $('#overview-window').style.setProperty('--x', percentage(view.start / item.duration * 100));
    $('#overview-window').style.setProperty('--w', percentage((view.end - view.start) / item.duration * 100));
  }

  function paintTransport() {
    if (dj.time < dj.view.start || dj.time > dj.view.end) {
      dj.view = transport.visibleWindow(track().duration, dj.time, dj.zoom);
      drawDeck();
    }
    const slider = $('#seek');
    if (document.activeElement !== slider || !dj.running) slider.value = dj.time;
    slider.setAttribute('aria-valuetext', time(dj.time, true));
    $('#play-position').value = time(dj.time, true);
    $('#bar-position').textContent = barTime(dj.time, track().bpm);
    $('#playhead').style.setProperty('--x', percentage(viewPercent(dj.time, dj.view)));
    const button = $('#play-toggle');
    const word = dj.running ? 'Pausar' : 'Reproducir';
    if (button.textContent.trim() !== word) {
      button.innerHTML = `${icon(dj.running ? 'pause' : 'play')} <span>${word}</span>`;
      button.setAttribute('aria-label', `${word} línea de tiempo de demostración`);
    }
    $('#loop-toggle').setAttribute('aria-pressed', dj.loop !== null);
    $('#loop-readout').textContent = dj.loop ? `${time(dj.loop.start)} → ${time(dj.loop.end)}` : 'Desactivado';
    const shade = $('#loop-shade');
    shade.hidden = !dj.loop || dj.loop.end < dj.view.start || dj.loop.start > dj.view.end;
    if (!shade.hidden) {
      const left = Math.max(0, viewPercent(dj.loop.start, dj.view));
      shade.style.setProperty('--x', percentage(left));
      shade.style.setProperty('--w', percentage(Math.min(100, viewPercent(dj.loop.end, dj.view)) - left));
    }
    $('#zoom-level').value = `${dj.zoom}×`;
    $('#zoom-out').setAttribute('aria-disabled', dj.zoom === 1);
    $('#zoom-in').setAttribute('aria-disabled', dj.zoom === 4);
    $$('[data-cue]').forEach((cue) => cue.setAttribute('aria-pressed', Number(cue.dataset.cue) === dj.cue));
  }

  function seekTo(seconds, cue = -1) {
    dj.time = transport.seek(seconds, track().duration);
    dj.cue = cue;
    if (dj.loop && (dj.time < dj.loop.start || dj.time >= dj.loop.end)) dj.loop = null;
    paintTransport();
  }

  function stop() {
    dj.running = false;
    cancelAnimationFrame(dj.frame);
    dj.frame = null;
  }

  function togglePlayback() {
    if (dj.running) {
      stop();
      paintTransport();
      return;
    }
    if (dj.time >= track().duration) seekTo(0);
    dj.running = true;
    paintTransport();
    let previous = performance.now();
    function tick(now) {
      dj.time = transport.advance(dj.time, Math.max(0, (now - previous) / 1000), track().duration, dj.loop);
      previous = now;
      if (dj.time >= track().duration) stop();
      paintTransport();
      if (dj.running) dj.frame = requestAnimationFrame(tick);
    }
    dj.frame = requestAnimationFrame(tick);
  }

  function bindDj() {
    drawDeck();
    paintTransport();
    $('#seek').addEventListener('input', (event) => seekTo(Number(event.target.value)));
    $('#play-toggle').addEventListener('click', togglePlayback);
    $('#restart').addEventListener('click', () => { stop(); seekTo(0); });
    $('#toggle-grid').addEventListener('click', (event) => {
      dj.grid = !dj.grid;
      event.currentTarget.setAttribute('aria-pressed', dj.grid);
      $('#deck-stage').classList.toggle('grid-on', dj.grid);
    });
    $('#loop-toggle').addEventListener('click', () => {
      if (dj.loop) dj.loop = null;
      else {
        const span = 60 / track().bpm * 16;
        const start = Math.min(Math.floor(dj.time / span) * span, track().duration - span);
        dj.loop = { start, end: start + span };
      }
      paintTransport();
    });
    for (const [selector, factor] of [['#zoom-out', 0.5], ['#zoom-in', 2]]) {
      $(selector).addEventListener('click', () => {
        const next = dj.zoom * factor;
        if (next < 1 || next > 4) return;
        dj.zoom = next;
        dj.view = transport.visibleWindow(track().duration, dj.time, dj.zoom);
        drawDeck();
        paintTransport();
      });
    }
    $$('[data-cue]').forEach((button) => button.addEventListener('click', () => {
      const cue = Number(button.dataset.cue);
      seekTo(cueSeconds(cue), cue);
    }));
  }

  function playlistButton({ id, name, items }) {
    return `<button type="button" class="playlist-choice" data-playlist="${id}" aria-pressed="${library.playlist.id === id}">
      ${name} <span aria-hidden="true">${items.length}</span>
    </button>`;
  }

  function libraryPage() {
    return `<div class="library-workspace">
      ${page('library', 'Biblioteca', 'Explora lanzamientos, crea una cola de demostración o abre una pista en Preparación de DJ.', {
        label: 'Colección de demostración', name: 'Sesión Night Transit', detail: `${tracks.length} pistas · ${Object.keys(albums).length} lanzamientos`,
      }, '<a class="listening-jump" href="#listening-desk">Ir a Reproduciendo ahora</a>')}
      <div class="library-grid">
        <aside class="collection-rail">
          <nav aria-label="Colección de la biblioteca">
            <div id="playlist-filters">
              <h2 class="collection-heading">Colección</h2>
              ${playlistButton(playlists[0])}
              <h2 class="collection-heading">Listas de reproducción</h2>
              <div class="collection-playlists" role="group" aria-label="Listas de reproducción">
                ${playlists.slice(1).map(playlistButton).join('')}
              </div>
            </div>
          </nav>
          <button type="button" id="queue-source" class="control">Usar como cola de demostración</button>
          <p class="collection-note">Navegar por la biblioteca no modifica la cola de demostración.</p>
        </aside>
        <div class="library-content">
          <section class="panel library-panel" aria-labelledby="collection-title">
            <header class="panel-head"><h2 id="collection-title">Todas las pistas</h2><span id="library-count" role="status"></span></header>
            <div class="filter-bar">
              <label class="filter-field" for="track-search"><span>Buscar pistas</span><span class="search-input">${icon('search')}<input id="track-search" name="track" type="search" placeholder="Título, artista o tonalidad…" autocomplete="off"></span></label>
              <label class="filter-field" for="genre-filter"><span>Género</span><select id="genre-filter">
                <option value="">Todos los géneros</option>${[...new Set(tracks.map(({ type }) => type))].map((genre) => `<option>${genre}</option>`).join('')}
              </select></label>
            </div>
            <div class="table-wrap" role="region" aria-label="Registro de pistas" tabindex="0"><table>
              <thead><tr><th scope="col">Pista</th><th scope="col" class="track-profile">Forma de onda de demostración</th><th scope="col">BPM</th><th scope="col">Tonalidad</th><th scope="col">Duración</th></tr></thead>
              <tbody id="track-rows"></tbody>
            </table></div>
          </section>
          <section class="album-shelf" aria-labelledby="album-title">
            <div id="album-filters">
              <header class="browse-heading">
                <h2 id="album-title">Álbumes</h2>
                <button type="button" class="control" data-album="" aria-pressed="${!library.album}">Todos los álbumes</button>
              </header>
              <ul id="album-sleeves" class="album-sleeves"></ul>
            </div>
          </section>
        </div>
      </div>
    </div>`;
  }

  function selectTrack(index) {
    if (!tracks[index] || trackIndex === index) return false;
    trackIndex = index;
    Object.assign(dj, { time: 0, cue: -1, loop: null, zoom: 1, view: { start: 0, end: track().duration } });
    return true;
  }

  function renderAlbumShelf() {
    const available = new Set(library.playlist.items.map(({ album }) => album));
    $('#album-sleeves').innerHTML = Object.entries(albums)
      .filter(([id]) => available.has(id))
      .map(([id, { name, artist, year, code }]) => `<li>
        <button type="button" class="album-choice" data-album="${id}" aria-pressed="${library.album === id}">
          <span class="album-cover">${sleeve(id)}<small aria-hidden="true">${code}</small></span>
          <strong>${name}</strong><span>${artist} · ${year}</span>
        </button></li>`).join('');
    $('[data-album=""]').setAttribute('aria-pressed', !library.album);
  }

  function renderTrackRows() {
    const { items, name } = library.playlist;
    const scoped = library.album ? items.filter(({ album }) => album === library.album) : items;
    const matches = filterTracks(scoped, library.query).filter(({ type }) => !library.genre || type === library.genre);
    $('#collection-title').textContent = library.album ? albums[library.album].name : name;
    $('#track-rows').innerHTML = matches.length ? matches.map((item) => {
      const index = tracks.indexOf(item);
      const selected = index === trackIndex;
      return `<tr class="${selected ? 'selected' : ''}"><td>
        <button type="button" class="track-choice" data-track="${index}" aria-pressed="${selected}">
          ${sleeve(item.album)}<span><strong>${item.title}</strong><small>${item.artist} · ${item.type}</small></span>
        </button>
        </td><td class="track-profile">${waveform({ seed: item.seed, size: 64, mode: 'fingerprint' })}</td>
        <td>${item.bpm}</td><td><span class="key-value">${item.key}</span></td><td>${time(item.duration)}</td></tr>`;
      }).join('') : '<tr><td colspan="5" class="empty">No se encontraron pistas. Borra la búsqueda o cambia los filtros.</td></tr>';
    $('#library-count').textContent = `${matches.length} de ${scoped.length} pistas`;
  }

  function sourceFilesForFolder(folderId) {
    return folderId === 'all' ? sourceFiles : sourceFiles.filter((file) => file.folderId === folderId);
  }

  function sourceQualityMarkup(file) {
    const quality = sourceQualityStates[file.condition];
    return `<span class="source-quality source-quality-${quality.id}" data-quality-state="${quality.id}"><i class="source-quality-icon" aria-hidden="true">${quality.icon}</i><span class="source-quality-label">${sourceQualityLabels[file.condition]}</span></span>`;
  }

  function sourceFileMatchesQuery(file, query) {
    const item = tracks[file.trackIndex];
    const normalized = query.trim().toLowerCase();
    return !normalized || [item.artist, item.title, `${item.title}.wav`]
      .some((value) => value.toLowerCase().includes(normalized));
  }

  function fakinMetadata(file) {
    const item = tracks[file.trackIndex];
    const folder = sourceFolders.find((entry) => entry.id === file.folderId) ?? sourceFolders[0];
    const album = albums[item.album];
    const minutes = Math.floor(item.duration / 60);
    const seconds = zero(item.duration % 60);
    return [
      sourceQualityLabels[file.condition], item.artist, item.title, `${item.title}.wav`, album.name,
      `/${folder.path}`, '44.100 Hz', '24', `/${folder.path}/${item.title}.wav`,
      `${minutes}:${seconds}`, `${Math.round(item.duration * 0.42)} MB`, '23/10/2025',
      'No detectado', file.condition === 'Poor' ? 'Revisar' : 'No detectado',
      file.condition === 'Poor' ? '−0,3 dBFS' : '—', file.evidence,
      '2.117 kb/s', `${minutes}:${seconds}`, '2.117 kb/s', 'wav', 'Electrónica', '20.000 Hz',
      '—', '—', 'stereo', '—', '—', '2025', '1', item.artist, 'No', 'Sintético', '0', '—',
    ];
  }

  function renderFakinFileTable() {
    const body = document.querySelector('#fakin-file-table-body');
    if (!body) return;
    const table = document.querySelector('.fakin-file-table');
    if (table) fakinColumnWidths.forEach((width, index) => {
      table.style.setProperty(`--fakin-column-width-${index}`, `${width}px`);
    });
    const files = sourceFilesForFolder(sourceFolderId)
      .filter((file) => sourceFileMatchesQuery(file, fakinQuery))
      .filter((file) => fakinCondition === 'all' || file.condition === fakinCondition);
    body.innerHTML = files.map((file) => {
      const selected = file.id === sourceFileId;
      return `<tr data-fakin-file="${file.id}" aria-selected="${selected}" tabindex="0">${fakinMetadata(file).map((value, index) => `<td>${index === 0 ? `<span class="fakin-quality-icon fakin-quality-${file.condition}" aria-hidden="true">${file.condition === 'Review' ? '☝' : fakinThumb}</span> ` : ''}${value}</td>`).join('')}</tr>`;
    }).join('') || `<tr><td class="fakin-empty" colspan="${fakinColumns.length}">No hay archivos sintéticos que coincidan con estos filtros.</td></tr>`;
    const selectedTrack = tracks[(sourceFiles.find((file) => file.id === sourceFileId) ?? sourceFiles[0]).trackIndex];
    const playerInfo = document.querySelector('#fakin-player-info');
    if (playerInfo) playerInfo.textContent = `${selectedTrack.artist} · ${selectedTrack.title} — Solo visual, sin audio`;
    document.querySelector('#fakin-folder-current').textContent =
      (sourceFolders.find((folder) => folder.id === sourceFolderId) ?? sourceFolders[0]).path;
  }

  function resizeFakinColumn(index, width) {
    if (!Number.isInteger(index) || index < 0 || index >= fakinColumnWidths.length) return;
    fakinColumnWidths[index] = Math.max(72, Math.min(520, width));
    document.querySelector('.fakin-file-table')?.style
      .setProperty(`--fakin-column-width-${index}`, `${fakinColumnWidths[index]}px`);
    document.querySelector(`[data-fakin-resize="${index}"]`)
      ?.setAttribute('aria-valuenow', String(fakinColumnWidths[index]));
  }

  function switchSourceMode(mode) {
    sourceViewMode = mode === 'fakin' ? 'fakin' : 'spek';
    const fakinActive = sourceViewMode === 'fakin';
    const step = document.querySelector('.source-check-step');
    const spekCanvas = document.querySelector('[data-source-check-react-root]');
    const fakinCanvas = document.querySelector('#fakin-library-view');
    if (step) step.setAttribute('data-source-mode', sourceViewMode);
    if (spekCanvas) spekCanvas.hidden = fakinActive;
    if (fakinCanvas) fakinCanvas.hidden = !fakinActive;
    ['spek', 'fakin'].forEach((mode) => {
      const button = document.querySelector('.spek-toolbar')?.querySelector(`[data-source-mode="${mode}"]`);
      if (button) button.setAttribute('aria-pressed', String(mode === sourceViewMode));
    });
    if (fakinActive) renderFakinFileTable();
  }

  function renderSourceFileTable() {
    const tableBody = document.querySelector('#source-file-table-body');
    if (!tableBody) return;
    const folder = sourceFolders.find((entry) => entry.id === sourceFolderId) ?? sourceFolders[0];
    const matches = sourceFilesForFolder(sourceFolderId)
      .filter((file) => sourceFileMatchesQuery(file, sourceFileQuery));
    tableBody.innerHTML = matches.length
      ? matches.map((file) => {
        const item = tracks[file.trackIndex];
        const selected = file.id === sourceFileId;
        return `<tr><td><button type="button" class="source-table-select" data-source-table-file="${file.id}" aria-label="Seleccionar ${item.title}.wav de ${item.artist}" aria-pressed="${selected}">${item.artist}</button></td><td>${item.title}</td><td><code>${item.title}.wav</code></td><td>${sourceQualityMarkup(file)}</td></tr>`;
      }).join('')
      : '<tr><td class="source-table-empty" colspan="4">No hay archivos sintéticos que coincidan en esta carpeta.</td></tr>';
    const table = document.querySelector('#source-file-table');
    if (table) table.setAttribute('aria-label', `Archivos sintéticos en ${folder.path}`);
    const count = document.querySelector('#source-file-count');
    if (count) count.textContent = `${matches.length} ${matches.length === 1 ? 'archivo sintético' : 'archivos sintéticos'}`;
  }

  function renderSourcePreview(file = sourceFiles.find((entry) => entry.id === sourceFileId) ?? sourceFiles[0]) {
    const preview = document.querySelector('#source-preview-panel');
    if (!preview || !file) return;
    if (sourcePreviewFileId !== file.id) {
      sourcePreviewFileId = file.id;
      sourcePreviewPlaying = false;
      sourcePreviewPosition = 0;
    }
    const item = tracks[file.trackIndex];
    const album = albums[item.album];
    const playLabel = sourcePreviewPlaying ? 'Pausar previsualización sintética' : 'Reproducir previsualización sintética';
    preview.innerHTML = `<header class="source-preview-heading"><span class="eyebrow">ARCHIVO SELECCIONADO</span><span class="source-preview-state">PREVISUALIZACIÓN SINTÉTICA</span></header>
      <div class="source-preview-body" data-source-preview-file="${file.id}">
        <div class="source-preview-artwork" role="img" aria-label="Imagen de portada sintética de ${album.name}">${sleeve(item.album)}<span aria-hidden="true">${album.code}</span></div>
        <div class="source-preview-metadata"><h2>${item.title}</h2><p class="source-preview-artist">${item.artist}</p>
          <dl><div><dt>Lanzamiento</dt><dd>${album.name}</dd></div><div><dt>Género</dt><dd>${item.type}</dd></div><div><dt>Duración</dt><dd>${time(item.duration)}</dd></div><div><dt>Nombre del archivo</dt><dd>${item.title}.wav</dd></div></dl>
        </div>
      </div>
      <section class="source-preview-transport" aria-label="Controles de previsualización sintética">
        <div class="source-preview-transport-controls">
          <button type="button" class="source-preview-toggle control" data-source-preview-toggle aria-label="${playLabel}" aria-pressed="${sourcePreviewPlaying}">${icon(sourcePreviewPlaying ? 'pause' : 'play')}<span>${sourcePreviewPlaying ? 'Pausar' : 'Reproducir'}</span></button>
          <label class="source-preview-timeline"><span class="visually-hidden">Posición de la previsualización sintética</span>
            <input type="range" min="0" max="${item.duration}" step="1" value="${sourcePreviewPosition}" data-source-preview-position aria-label="Posición de la previsualización sintética" aria-valuetext="${time(sourcePreviewPosition)} de ${time(item.duration)}">
          </label>
          <output class="source-preview-position" data-source-preview-position-label>${time(sourcePreviewPosition)}</output>
          <span class="source-preview-duration">${time(item.duration)}</span>
        </div>
        <dl class="source-preview-tech" aria-label="Metadatos técnicos sintéticos">
          <div><dt>Formato</dt><dd class="source-preview-format">WAV</dd></div>
          <div><dt>Frecuencia de muestreo</dt><dd class="source-preview-sample-rate">44,1 kHz</dd></div>
          <div><dt>Profundidad de bits</dt><dd class="source-preview-bit-depth">24 bits</dd></div>
        </dl>
        <p class="source-preview-disclaimer">Previsualización ilustrativa · no se reproduce audio</p>
      </section>`;
  }

  function updateSourcePreviewPosition(value) {
    const input = document.querySelector('[data-source-preview-position]');
    const output = document.querySelector('[data-source-preview-position-label]');
    if (!input || !output) return;
    const duration = Number(input.max);
    const position = Math.max(0, Math.min(Number(value) || 0, duration));
    sourcePreviewPosition = position;
    input.setAttribute('aria-valuetext', `${time(position)} de ${time(duration)}`);
    output.textContent = time(position);
  }

  function bindSourceCheck() {
    const search = document.querySelector('#source-file-search');
    const container = document.querySelector('#source-file-table');
    const preview = document.querySelector('#source-preview-panel');
    const handleSearch = () => {
      sourceFileQuery = search.value;
      renderSourceFileTable();
    };
    const handleSelection = (event) => {
      const button = event.target.closest('[data-source-table-file]');
      if (!button) return;
      const file = sourceFiles.find((entry) => entry.id === button.dataset.sourceTableFile);
      if (file && sourceFilesForFolder(sourceFolderId).includes(file)) selectSourceFile(file);
    };
    const handlePreviewClick = (event) => {
      const button = event.target.closest('[data-source-preview-toggle]');
      if (!button) return;
      sourcePreviewPlaying = !sourcePreviewPlaying;
      const label = sourcePreviewPlaying ? 'Pausar previsualización sintética' : 'Reproducir previsualización sintética';
      button.setAttribute('aria-label', label);
      button.setAttribute('aria-pressed', String(sourcePreviewPlaying));
      button.innerHTML = `${icon(sourcePreviewPlaying ? 'pause' : 'play')}<span>${sourcePreviewPlaying ? 'Pausar' : 'Reproducir'}</span>`;
    };
    const handlePreviewInput = (event) => {
      if (event.target.matches('[data-source-preview-position]')) updateSourcePreviewPosition(event.target.value);
    };
    const handleToolbarClick = (event) => {
      const mode = event.target.closest('[data-source-mode]');
      if (mode) switchSourceMode(mode.dataset.sourceMode);
    };
    const handleFakinInput = (event) => {
      if (event.target.matches('#fakin-file-search')) fakinQuery = event.target.value;
      if (event.target.matches('#fakin-quality-filter')) fakinCondition = event.target.value;
      renderFakinFileTable();
    };
    const handleFakinClick = (event) => {
      const filter = event.target.closest('[data-fakin-filter]');
      if (filter) {
        fakinCondition = filter.dataset.fakinFilter;
        const select = document.querySelector('#fakin-quality-filter');
        if (select) select.value = fakinCondition;
        renderFakinFileTable();
        return;
      }
      const transport = event.target.closest('[data-fakin-transport]');
      if (transport) {
        const action = transport.dataset.fakinTransport;
        if (action === 'play') fakinPlaying = !fakinPlaying;
        if (action === 'stop') fakinPlaying = false;
        if (action === 'previous' || action === 'next') {
          const visible = sourceFilesForFolder(sourceFolderId).filter((file) => sourceFileMatchesQuery(file, fakinQuery) && (fakinCondition === 'all' || file.condition === fakinCondition));
          const index = visible.findIndex((file) => file.id === sourceFileId);
          if (visible.length) selectSourceFile(visible[(index + (action === 'next' ? 1 : visible.length - 1) + visible.length) % visible.length]);
          fakinPlaying = false;
        }
        const play = document.querySelector('[data-fakin-transport="play"]');
        if (play) { play.setAttribute('aria-pressed', String(fakinPlaying)); play.setAttribute('aria-label', fakinPlaying ? 'Pausar simulación' : 'Reproducir simulación'); play.textContent = fakinPlaying ? 'Ⅱ' : '▶'; }
        renderFakinFileTable();
        return;
      }
      const folder = event.target.closest('[data-fakin-folder]');
      if (folder) {
        sourceFolderId = folder.dataset.fakinFolder;
        const visible = sourceFilesForFolder(sourceFolderId);
        if (!visible.some((file) => file.id === sourceFileId) && visible[0]) selectSourceFile(visible[0]);
        document.querySelectorAll('[data-fakin-folder]').forEach((button) => {
          button.setAttribute('aria-current', button.dataset.fakinFolder === sourceFolderId ? 'location' : 'false');
        });
        renderFakinFileTable();
        return;
      }
      const row = event.target.closest('[data-fakin-file]');
      if (row) {
        const file = sourceFiles.find((entry) => entry.id === row.dataset.fakinFile);
        if (file) selectSourceFile(file);
        renderFakinFileTable();
        document.querySelector(`[data-fakin-file="${row.dataset.fakinFile}"]`)?.focus();
      }
    };
    const handleFakinKeydown = (event) => {
      const resizeHandle = event.target.closest('[data-fakin-resize]');
      if (resizeHandle && ['ArrowLeft', 'ArrowRight'].includes(event.key)) {
        event.preventDefault();
        const index = Number(resizeHandle.dataset.fakinResize);
        resizeFakinColumn(index, fakinColumnWidths[index] + (event.key === 'ArrowRight' ? 12 : -12));
        return;
      }
      if (!['Enter', ' '].includes(event.key)) return;
      const row = event.target.closest('[data-fakin-file]');
      if (!row) return;
      event.preventDefault();
      handleFakinClick({ target: row });
    };
    const handleFakinPointerDown = (event) => {
      const handle = event.target.closest('[data-fakin-resize]');
      if (!handle) return;
      event.preventDefault();
      const index = Number(handle.dataset.fakinResize);
      fakinResizeDrag = { index, startX: event.clientX, startWidth: fakinColumnWidths[index] };
    };
    const handleFakinPointerMove = (event) => {
      if (fakinResizeDrag) resizeFakinColumn(fakinResizeDrag.index,
        fakinResizeDrag.startWidth + event.clientX - fakinResizeDrag.startX);
    };
    const handleFakinPointerUp = () => { fakinResizeDrag = null; };
    search.addEventListener('input', handleSearch);
    container.addEventListener('click', handleSelection);
    preview.addEventListener('click', handlePreviewClick);
    preview.addEventListener('input', handlePreviewInput);
    document.querySelector('.spek-toolbar').addEventListener('click', handleToolbarClick);
    document.querySelector('#fakin-library-view').addEventListener('input', handleFakinInput);
    document.querySelector('#fakin-library-view').addEventListener('click', handleFakinClick);
    document.querySelector('#fakin-library-view').addEventListener('keydown', handleFakinKeydown);
    document.querySelector('#fakin-library-view').addEventListener('pointerdown', handleFakinPointerDown);
    window.addEventListener('pointermove', handleFakinPointerMove);
    window.addEventListener('pointerup', handleFakinPointerUp);
    switchSourceMode(sourceViewMode);
    renderSourceFileTable();
    renderSourcePreview();
    return () => {
      search.removeEventListener('input', handleSearch);
      container.removeEventListener('click', handleSelection);
      preview.removeEventListener('click', handlePreviewClick);
      preview.removeEventListener('input', handlePreviewInput);
      document.querySelector('.spek-toolbar').removeEventListener('click', handleToolbarClick);
      document.querySelector('#fakin-library-view').removeEventListener('input', handleFakinInput);
      document.querySelector('#fakin-library-view').removeEventListener('click', handleFakinClick);
      document.querySelector('#fakin-library-view').removeEventListener('keydown', handleFakinKeydown);
      document.querySelector('#fakin-library-view').removeEventListener('pointerdown', handleFakinPointerDown);
      window.removeEventListener('pointermove', handleFakinPointerMove);
      window.removeEventListener('pointerup', handleFakinPointerUp);
    };
  }

  function renderLibraryFolder(folderId) {
    const folder = sourceFolders.find((entry) => entry.id === folderId);
    if (!folder) return;
    sourceFolderId = folder.id;
    document.querySelectorAll('[data-library-folder]').forEach((button) => {
      const selected = button.dataset.libraryFolder === sourceFolderId;
      button.setAttribute('aria-pressed', String(selected));
      button.classList.toggle('is-selected', selected);
      button.querySelector('span').textContent = selected ? '▾' : '▸';
    });
    document.querySelector('#library-folder-path').textContent = folder.path;
    const files = sourceFilesForFolder(sourceFolderId);
    const fileList = document.querySelector('#library-folder-files');
    fileList.setAttribute('aria-label', `Archivos sintéticos de demostración en ${folder.path}`);
    fileList.innerHTML = files.length
      ? `${files.map((file) => {
        const item = tracks[file.trackIndex];
        return `<div class="tree-file-row"><i class="tree-file file-audio" aria-hidden="true"></i><span>${item.title}.wav</span></div>`;
      }).join('')}<div class="tree-file-row tree-muted">Archivos sintéticos de prueba · solo lectura</div>`
      : '<div class="tree-file-row tree-muted">No hay archivos sintéticos de demostración</div>';
    if (!files.some((file) => file.id === sourceFileId) && files[0]) sourceFileId = files[0].id;
    renderSourceFileTable();
    if (active === 'source-check') renderSourceInspector();
  }

  function bindLibraryFolders() {
    const folderList = document.querySelector('#library-folder-list');
    folderList.addEventListener('click', (event) => {
      const button = event.target.closest('[data-library-folder]');
      if (button) renderLibraryFolder(button.dataset.libraryFolder);
    });
    renderLibraryFolder(sourceFolderId);
  }

  function selectedSourceFile() {
    return sourceFiles.find((file) => file.id === sourceFileId) ?? sourceFiles[0];
  }

  function selectedSourceTrack() {
    return tracks[selectedSourceFile().trackIndex];
  }

  function sourceCheckState(item = selectedSourceTrack()) {
    const selectedFile = selectedSourceFile();
    const folder = sourceFolders.find((entry) => entry.id === sourceFolderId) ?? sourceFolders[0];
    const quality = sourceQualityStates[selectedFile.condition];
    return {
      filename: `${item.title}.wav`,
      artist: item.artist,
      type: item.type,
      duration: item.duration,
      folderPath: folder.path,
      quality: { ...quality, label: sourceQualityLabels[selectedFile.condition], evidence: selectedFile.evidence },
    };
  }

  function updateSourceCheckDetails(item) {
    const title = document.querySelector('#source-check-title');
    const breadcrumb = document.querySelector('#breadcrumb-file');
    const lead = document.querySelector('.source-fact-lead');
    if (!title || !lead) return;
    const filename = `${item.title}.wav`;
    title.textContent = filename;
    if (breadcrumb) breadcrumb.textContent = filename;
    const detail = lead.querySelector('p');
    if (detail) detail.textContent = `${item.artist} · ${item.type} · ${time(item.duration)}`;
    sourceCheckReact?.update(sourceCheckState(item));
  }

  function renderSourceInspector() {
    const selectedFile = selectedSourceFile();
    const selectedTrack = selectedSourceTrack();
    const currentFolder = sourceFolders.find((folder) => folder.id === sourceFolderId) ?? sourceFolders[0];
    const tabId = sourceInspectorTab === 'health' ? 'source-health-tab' : 'source-library-tab';
    const content = sourceInspectorTab === 'health'
      ? `<section class="source-health-detail" role="tabpanel" id="source-inspector-panel" aria-labelledby="${tabId}">
          <span class="source-demo-label">EVIDENCIA DE DEMOSTRACIÓN · SOLO SINTÉTICA</span>
          <strong>${selectedTrack.title}.wav</strong>
          ${sourceQualityMarkup(selectedFile)}
          <p>${selectedFile.evidence}</p>
          <p class="source-health-caveat">Estado ilustrativo del archivo de prueba; no es una medición de un archivo de audio.</p>
        </section>`
      : `<section class="source-library-panel" role="tabpanel" id="source-inspector-panel" aria-labelledby="${tabId}">
          <div class="source-folder-path"><span>Carpeta actual</span><strong>${currentFolder.path}</strong></div>
          <nav class="source-folder-tree" aria-label="Carpetas sintéticas de demostración">
            ${sourceFolders.map((folder) => `<button type="button" data-source-folder="${folder.id}" aria-current="${folder.id === sourceFolderId ? 'location' : 'false'}"><span aria-hidden="true">${folder.id === 'all' ? '▾' : '▸'}</span>${folder.name}</button>`).join('')}
          </nav>
          <div class="source-file-list" aria-label="Archivos en ${currentFolder.path}">
            ${sourceFilesForFolder(sourceFolderId).map((file) => {
              const item = tracks[file.trackIndex];
              return `<button type="button" class="source-file-row" data-source-file="${file.id}" aria-pressed="${file.id === sourceFileId}">
                <span class="source-file-name"><i aria-hidden="true">♫</i><span><strong>${item.title}.wav</strong><small>${item.artist} · ${time(item.duration)}</small></span></span>
                <span class="source-condition source-condition-${file.condition.toLowerCase()}">${sourceQualityLabels[file.condition]}</span>
                <small class="source-file-evidence">Evidencia de demostración · ${file.evidence}</small>
              </button>`;
            }).join('') || '<p class="source-empty-state">No hay pistas de demostración en esta carpeta.</p>'}
          </div>
        </section>`;
    inspectorContent.innerHTML = `<div class="inspector-caption">PASO ACTUAL</div><strong id="inspector-step">Comprobación de origen</strong>
      <p id="inspector-description">Verificación del origen en modo de solo lectura · biblioteca sintética</p>
      <div class="source-inspector-tabs" role="tablist" aria-label="Panel de inspección de comprobación de origen">
        <button type="button" role="tab" id="source-library-tab" data-source-tab="library" aria-selected="${sourceInspectorTab === 'library'}" aria-controls="source-inspector-panel" tabindex="${sourceInspectorTab === 'library' ? '0' : '-1'}">Biblioteca</button>
        <button type="button" role="tab" id="source-health-tab" data-source-tab="health" aria-selected="${sourceInspectorTab === 'health'}" aria-controls="source-inspector-panel" tabindex="${sourceInspectorTab === 'health' ? '0' : '-1'}">Estado</button>
      </div>${content}<p class="inspector-note">Solo se muestran datos sintéticos. No se abren archivos del usuario ni se reproduce audio.</p>`;
    updateSourceCheckDetails(selectedTrack);
    renderSourcePreview(selectedFile);
  }

  function selectSourceFile(file) {
    sourceFileId = file.id;
    trackIndex = file.trackIndex;
    renderSourceFileTable();
    renderSourceInspector();
  }

  function handleSourceInspectorClick(event) {
    if (active !== 'source-check') return;
    const tab = event.target.closest('[data-source-tab]');
    if (tab) {
      sourceInspectorTab = tab.dataset.sourceTab;
      renderSourceInspector();
      inspectorContent.querySelector(`[data-source-tab="${sourceInspectorTab}"]`).focus();
      return;
    }
    const folder = event.target.closest('[data-source-folder]');
    if (folder) {
      sourceFolderId = folder.dataset.sourceFolder;
      const visibleFiles = sourceFilesForFolder(sourceFolderId);
      if (!visibleFiles.some((file) => file.id === sourceFileId) && visibleFiles[0]) sourceFileId = visibleFiles[0].id;
      selectSourceFile(sourceFiles.find((file) => file.id === sourceFileId));
      inspectorContent.querySelector(`[data-source-folder="${sourceFolderId}"]`)?.focus();
      return;
    }
    const row = event.target.closest('[data-source-file]');
    if (row) {
      const file = sourceFiles.find((entry) => entry.id === row.dataset.sourceFile);
      if (!file) return;
      selectSourceFile(file);
      inspectorContent.querySelector(`[data-source-file="${sourceFileId}"]`)?.focus();
    }
  }

  function handleSourceInspectorKeydown(event) {
    if (active !== 'source-check' || !event.target.matches('[data-source-tab]')) return;
    if (!['ArrowLeft', 'ArrowRight'].includes(event.key)) return;
    event.preventDefault();
    sourceInspectorTab = sourceInspectorTab === 'library' ? 'health' : 'library';
    renderSourceInspector();
    inspectorContent.querySelector(`[data-source-tab="${sourceInspectorTab}"]`).focus();
  }

  document.querySelector('#inspector-panel').addEventListener('click', handleSourceInspectorClick);
  document.querySelector('#inspector-panel').addEventListener('keydown', handleSourceInspectorKeydown);

  function bindLibrary() {
    const search = $('#track-search');
    const genre = $('#genre-filter');
    const queueButton = $('#queue-source');
    search.value = library.query;
    genre.value = library.genre;

    function updateQueueButton() {
      const name = library.playlist.name;
      queueButton.textContent = library.playlist === queueSource ? `${name} está en la cola` : `Añadir ${name.toLowerCase()} a la cola`;
      queueButton.setAttribute('aria-disabled', library.playlist === queueSource);
    }

    search.addEventListener('input', () => { library.query = search.value; renderTrackRows(); });
    genre.addEventListener('change', () => { library.genre = genre.value; renderTrackRows(); });
    $('#playlist-filters').addEventListener('click', (event) => {
      const id = event.target.closest('[data-playlist]')?.dataset.playlist;
      const playlist = playlists.find((entry) => entry.id === id);
      if (!playlist || playlist === library.playlist) return;
      library.playlist = playlist;
      library.album = '';
      $$('[data-playlist]').forEach((choice) => choice.setAttribute('aria-pressed', choice.dataset.playlist === id));
      renderAlbumShelf();
      renderTrackRows();
      updateQueueButton();
    });
    $('#album-filters').addEventListener('click', (event) => {
      const button = event.target.closest('[data-album]');
      if (!button) return;
      library.album = button.dataset.album;
      $$('[data-album]').forEach((choice) => choice.setAttribute('aria-pressed', choice.dataset.album === library.album));
      renderTrackRows();
    });
    $('#track-rows').addEventListener('click', (event) => {
      const button = event.target.closest('[data-track]');
      if (!button || !selectTrack(Number(button.dataset.track))) return;
      renderTrackRows();
      renderListeningDesk(true);
      $(`[data-track="${trackIndex}"]`).focus({ preventScroll: true });
    });
    queueButton.addEventListener('click', () => {
      if (queueSource === library.playlist) return;
      queueSource = library.playlist;
      updateQueueButton();
      $('#queue-details', desk).open = true;
      renderListeningDesk(true);
    });
    renderAlbumShelf();
    renderTrackRows();
    updateQueueButton();
  }

  function restorationPage() {
    return `${page('restoration', 'Restauración', 'Inspecciona las incidencias marcadas y compara dos vistas sintéticas de una transferencia de vinilo.', {
      label: 'Revisar el origen', name: 'Transferencia de vinilo', detail: 'Toma de demostración · fragmento de 40 segundos',
      specs: [['Incidencias marcadas', zero(issues.length)]],
    })}
      <div class="restoration-console">
        <section class="panel" aria-label="Previsualización de restauración">
          ${panel('Transferencia de vinilo · toma de demostración', 'Fragmento de 40 s')}
          <div class="sub-toolbar" role="group" aria-label="Vista de transferencia">
            <button class="control" data-preview="false">Vista del original</button><button class="control" data-preview="true">Previsualización del tratamiento</button>
          </div>
          <div class="restore-stage" id="restore-stage"></div>
        </section>
        <div class="review-console">
          <section class="panel" aria-label="Mapa de incidencias">
            ${panel('Mapa de incidencias', '03 incidencias')}
            <div class="cue-list">${issues.map((issue, i) => `<button class="cue-row" data-issue="${i}">
              <span class="cue-letter gold">${zero(i + 1)}</span>
              <span class="cue-name">${issue.name}<small>${issue.kind}</small></span>
              <span class="cue-time">${time(issue.time, true)}</span></button>`).join('')}</div>
            <div class="panel-actions"><button id="review-issue" class="control"></button></div>
            <p class="panel-note" id="review-count" role="status"></p>
          </section>
          <section class="panel issue-detail" aria-label="Incidencia seleccionada">
            ${panel('Incidencia seleccionada')}
            <div class="inside issue-context" id="issue-context"></div>
          </section>
        </div>
      </div>`;
  }

  function bindRestoration() {
    function paint() {
      const issue = issues[restore.issue];
      $('#restore-stage').innerHTML = `<div class="even-axis"><span>00:00</span><span>00:10</span><span>00:20</span><span>00:30</span><span>00:40</span></div>
        <div class="restore-plot ${restore.preview ? 'is-preview' : ''}" aria-hidden="true">
          <div class="centerline"></div>${waveform({ seed: restore.preview ? 52 : 49, mode: 'neutral' })}
          ${issues.map((entry, i) => `<div class="issue-band ${i === restore.issue ? 'current' : ''}" style="--x:${entry.start}%;--w:8%"><b>${zero(i + 1)}</b></div>`).join('')}
        </div>`;
      $('#issue-context').innerHTML = `<p class="event-readout">${restore.preview ? 'Tratamiento ilustrativo' : 'Origen sintético'} <span>·</span> ${time(issue.time, true)}</p>
        <h3>${issue.name}</h3><p>${issue.description}</p>
        <p class="context-note">Las dos trazas son datos de ejemplo. Esta demostración no repara audio.</p>`;
      $$('[data-preview]').forEach((button) => button.setAttribute('aria-pressed', String(restore.preview) === button.dataset.preview));
      $$('[data-issue]').forEach((button) => button.setAttribute('aria-pressed', Number(button.dataset.issue) === restore.issue));
      $('#review-issue').textContent = restore.reviewed.has(restore.issue) ? 'Marcar como pendiente de revisión' : 'Marcar como revisada';
      $('#review-count').textContent = `${restore.reviewed.size} de ${issues.length} incidencias revisadas`;
    }
    $$('[data-issue]').forEach((button) => button.addEventListener('click', () => { restore.issue = Number(button.dataset.issue); paint(); }));
    $$('[data-preview]').forEach((button) => button.addEventListener('click', () => { restore.preview = button.dataset.preview === 'true'; paint(); }));
    $('#review-issue').addEventListener('click', () => {
      if (restore.reviewed.has(restore.issue)) restore.reviewed.delete(restore.issue);
      else restore.reviewed.add(restore.issue);
      paint();
    });
    paint();
  }

  function warpPage() {
    return `${page('warp', 'Ajuste de tempo', 'Selecciona un clip de la disposición e inspecciona y ajusta sus anclajes rítmicos.', {
      label: 'Sesión de demostración', name: 'Night Transit', detail: `${clips.length} pistas de clips`,
      specs: [['Tempo', '128 BPM'], ['Compás', '4 / 4']],
    })}
      <div class="warp-console">
        <section class="panel arrangement" aria-label="Disposición">
          ${panel('Disposición', '128 BPM · 4 / 4')}
          <div class="arrangement-axis"><span></span><div><span>1.1</span><span>5.1</span><span>9.1</span><span>13.1</span><span>17.1</span></div></div>
          ${clips.map((clip, i) => `<div class="arrangement-row">
            <span class="lane-label"><small>${zero(i + 1)}</small>${i === 0 ? 'Referencia' : i === 1 ? 'Plato A' : 'Capa'}</span>
            <div class="clip-lane"><button class="clip-button ${clip.color}" data-clip="${i}" style="--x:${clip.left}%;--w:${clip.width}%">
              <span>${clip.name}</span>${waveform({ seed: 6 + i * 3, mode: 'neutral', size: 160 })}</button></div>
          </div>`).join('')}
        </section>
        <div class="work-grid warp-detail">
          <section class="panel" aria-label="Detalles del clip">
            ${panel('Detalles del clip', '<span id="clip-name"></span>')}
            <div class="clip-detail">
              <div class="even-axis" aria-hidden="true"><span>1.1</span><span>3.1</span><span>5.1</span><span>7.1</span><span>9.1</span></div>
              <div class="warp-wave" id="warp-wave"></div>
            </div>
            <p class="panel-note">Los anclajes numerados mantienen su orden. Ajusta el anclaje seleccionado desde el inspector.</p>
          </section>
          <section class="panel" aria-label="Inspector de anclajes de tempo">
            ${panel('Anclajes de tempo', 'Desplazamiento en pulsos de demostración')}
            <div class="inside"><label class="filter-field" for="warp-anchor"><span>Anclaje</span><select id="warp-anchor">
              ${[1, 2, 3, 4].map((i) => `<option value="${i - 1}">Anclaje ${zero(i)}</option>`).join('')}</select></label>
              <dl class="data-lines"><div><dt>Desplazamiento</dt><dd><output id="warp-offset" for="warp-anchor"></output></dd></div></dl>
              <div class="inline-controls"><button id="nudge-back" class="control">−1 pulso</button><button id="nudge-forward" class="control">+1 pulso</button></div>
              <button id="reset-warp" class="control reset-warp">Restablecer anclaje</button>
            </div>
          </section>
        </div>
      </div>`;
  }

  function warpEditorPage() {
    return editorStep('warp', 'Ajuste de tempo', 'Alinea el tiempo del clip con una disposición inspirada en Ableton y anclajes rítmicos editables.', `
      <section class="panel arrangement" data-panel-id="arrangement" aria-label="Vista de clips inspirada en Ableton">
        ${panel('Disposición · Vista de clips', '128 BPM · 4 / 4')}
        <div class="arrangement-axis"><span></span><div><span>1.1</span><span>5.1</span><span>9.1</span><span>13.1</span><span>17.1</span></div></div>
        ${clips.map((clip, i) => `<div class="arrangement-row"><span class="lane-label"><small>${zero(i + 1)}</small>${i === 0 ? 'Referencia' : i === 1 ? 'Plato A' : 'Capa'}</span><div class="clip-lane"><button class="clip-button ${clip.color}" data-clip="${i}" aria-pressed="${i === arrangement.clip}" style="--x:${clip.left}%;--w:${clip.width}%"><span>${clip.name}</span>${waveform({ seed: 6 + i * 3, mode: 'neutral', size: 160 })}</button></div></div>`).join('')}
      </section>
      <section class="panel" data-panel-id="warp-map" aria-label="Detalles del clip y mapa de tempo">
        ${panel('Detalles del clip', '<span id="clip-name"></span> · mapa compartido')}
        <div class="clip-detail"><div class="even-axis" aria-hidden="true"><span>1.1</span><span>3.1</span><span>5.1</span><span>7.1</span><span>9.1</span></div><div class="warp-wave" id="warp-wave" data-warp-map="shared"></div></div>
        <div class="inside warp-inspector"><label class="filter-field" for="warp-anchor"><span>Anclaje</span><select id="warp-anchor">${[1, 2, 3, 4].map((i) => `<option value="${i - 1}">Anclaje ${zero(i)}</option>`).join('')}</select></label>
          <dl class="data-lines"><div><dt>Desplazamiento</dt><dd><output id="warp-offset" for="warp-anchor"></output></dd></div></dl>
          <div class="inline-controls"><button id="nudge-back" class="control">−1 pulso</button><button id="nudge-forward" class="control">+1 pulso</button><button id="reset-warp" class="control">Restablecer anclaje</button></div></div>
        <p class="panel-note">La edición de Hot Cues y de la cuadrícula utiliza el mismo mapa de tempo y ritmo.</p>
      </section>`);
  }

  function bindWarp() {
    const selector = $('#warp-anchor');
    function paint() {
      const clip = clips[arrangement.clip];
      const offsets = arrangement.offsets[arrangement.clip];
      $('#clip-name').textContent = clip.name;
      selector.value = arrangement.marker;
      $('#warp-offset').value = signed(offsets[arrangement.marker]) + ' pulsos';
      $('#reset-warp').setAttribute('aria-disabled', offsets[arrangement.marker] === 0);
      $$('[data-clip]').forEach((button) => button.setAttribute('aria-pressed', Number(button.dataset.clip) === arrangement.clip));
      $('#warp-wave').innerHTML = `<div class="centerline"></div>
        ${waveform({ size: 410, seed: 6 + arrangement.clip * 3, mode: 'neutral' })}
        ${clip.points.map((point, i) => `<button class="anchor-marker" data-anchor="${i}" aria-label="Anclaje ${zero(i + 1)}" aria-pressed="${i === arrangement.marker}" style="--x:${point + offsets[i]}%"><b>${zero(i + 1)}</b></button>`).join('')}`;
    }
    function nudge(delta) {
      const { clip, marker } = arrangement;
      const points = clips[clip].points;
      const offsets = arrangement.offsets[clip];
      const neighbor = marker + Math.sign(delta);
      const boundary = points[neighbor] === undefined ? (delta > 0 ? 100 : 0) : points[neighbor] + offsets[neighbor];
      offsets[marker] = warp.offset(points[marker], offsets[marker], delta, boundary);
      paint();
    }
    $$('[data-clip]').forEach((button) => button.addEventListener('click', () => {
      arrangement.clip = Number(button.dataset.clip);
      arrangement.marker = 1;
      paint();
    }));
    selector.addEventListener('change', () => { arrangement.marker = Number(selector.value); paint(); });
    $('#warp-wave').addEventListener('click', (event) => {
      const marker = event.target.closest('[data-anchor]');
      if (!marker) return;
      arrangement.marker = Number(marker.dataset.anchor);
      paint();
      $(`[data-anchor="${arrangement.marker}"]`).focus();
    });
    $('#nudge-back').addEventListener('click', () => nudge(-1));
    $('#nudge-forward').addEventListener('click', () => nudge(1));
    $('#reset-warp').addEventListener('click', () => {
      const points = clips[arrangement.clip].points;
      const offsets = arrangement.offsets[arrangement.clip];
      const center = arrangement.marker;
      const original = points[center];
      // Restore the chosen position without allowing adjacent edited anchors to cross it.
      offsets[center] = 0;
      for (let left = center - 1; left >= 0 && points[left] + offsets[left] >= original - (center - left - 1); left -= 1) offsets[left] = 0;
      for (let right = center + 1; right < points.length && points[right] + offsets[right] <= original + (right - center - 1); right += 1) offsets[right] = 0;
      paint();
    });
    paint();
  }

  function samplePage() {
    return `${page('sample-repair', 'Reparación de muestras', 'Redibuja puntos individuales en un breve fragmento de forma de onda sintética.', {
      label: 'Origen del lápiz', name: 'Impulso sintético', detail: 'Amplitud normalizada',
      specs: [['Muestras', sample.editor.values.length]],
    })}
      <div class="sample-console">
        <section class="panel" aria-label="Forma de onda de muestra">
          ${panel('Forma de onda de muestra', '17 muestras · ampliación máxima')}
          <div class="sample-stage"><div class="sample-axis" aria-hidden="true"><span>+100</span><span>0</span><span>−100</span></div>
            <div id="sample-plot" aria-hidden="true"><svg id="sample-svg" viewBox="0 0 1000 300" preserveAspectRatio="none"></svg></div>
          </div>
          <div class="sample-ruler" aria-hidden="true"><span>000</span><span>004</span><span>008</span><span>012</span><span>016</span></div>
          <p class="panel-note">Dibuja sobre la forma de onda o selecciona una muestra y ajusta su amplitud con las teclas de flecha.</p>
        </section>
        <section class="panel sample-controls-panel" aria-label="Controles de muestra">
          <header class="panel-head"><h2>Controles de muestra</h2><span class="mode-label">${icon('sample-repair')} Lápiz</span></header>
          <div class="sample-dock">
            <label class="filter-field" for="sample-index"><span>Índice de muestra</span><select id="sample-index">
              ${sample.editor.values.map((_, i) => `<option value="${i}">${zero(i, 3)}</option>`).join('')}</select></label>
            <div class="sample-amplitude">
              <label for="sample-value">Amplitud</label>
              <div class="sample-value-line"><input type="range" id="sample-value" min="-100" max="100" step="1"><output id="sample-readout" for="sample-value"></output></div>
            </div>
            <div class="inline-controls"><button id="undo-sample" class="control" aria-disabled="true">Deshacer edición</button><button id="reset-sample" class="control" aria-disabled="true">Restablecer muestras</button></div>
          </div>
          <p class="panel-note" id="sample-status" role="status">Datos de ejemplo originales cargados.</p>
        </section>
      </div>`;
  }

  function bindSample() {
    const plot = $('#sample-plot');
    const editor = sample.editor;
    const selector = $('#sample-index');
    const slider = $('#sample-value');
    const status = $('#sample-status');
    let pointer = null;

    function paint() {
      const values = editor.values;
      const dots = values.map((value, i) => ({ x: 20 + i / (values.length - 1) * 960, y: 150 - value * 1.35 }));
      $('#sample-svg').innerHTML = `<path class="sample-midline" d="M0 150H1000"/>
        ${dots.map(({ x }) => `<path class="sample-gridline" d="M${x} 0V300"/>`).join('')}
        <path class="sample-guide" d="M${dots[sample.index].x} 0V300"/>
        <polyline class="sample-line" points="${dots.map(({ x, y }) => `${x},${y}`).join(' ')}"/>
        ${dots.map(({ x, y }, i) => `<ellipse class="sample-dot ${i === sample.index ? 'current' : ''}" cx="${x}" cy="${y}" rx="5.5" ry="5.5"/>`).join('')}`;
      selector.value = sample.index;
      slider.value = values[sample.index];
      slider.setAttribute('aria-valuetext', signed(values[sample.index]));
      $('#sample-readout').value = signed(values[sample.index]);
      $('#undo-sample').setAttribute('aria-disabled', !editor.canUndo);
      $('#reset-sample').setAttribute('aria-disabled', !editor.changed);
    }

    function pencil(event) {
      const rect = plot.getBoundingClientRect();
      const { index, value } = samples.pointAt(
        ((event.clientX - rect.left) / rect.width - .02) / .96,
        ((event.clientY - rect.top) / rect.height - .05) / .9,
        editor.values.length,
      );
      sample.index = index;
      editor.strokeTo(index, value);
      paint();
    }

    plot.addEventListener('pointerdown', (event) => {
      if (event.button !== 0 || pointer !== null) return;
      pointer = event.pointerId;
      plot.setPointerCapture(pointer);
      editor.begin();
      pencil(event);
    });
    plot.addEventListener('pointermove', (event) => { if (pointer === event.pointerId) pencil(event); });
    plot.addEventListener('pointerup', (event) => {
      if (pointer !== event.pointerId) return;
      pencil(event);
      pointer = null;
      editor.commit();
      paint();
      status.textContent = `El trazo del lápiz terminó en la muestra ${zero(sample.index, 3)}.`;
    });
    function cancelStroke(event) {
      if (pointer !== event.pointerId) return;
      pointer = null;
      editor.cancel();
      paint();
      status.textContent = 'Se canceló el trazo del lápiz.';
    }
    plot.addEventListener('pointercancel', cancelStroke);
    plot.addEventListener('lostpointercapture', cancelStroke);
    selector.addEventListener('change', () => { sample.index = Number(selector.value); paint(); });
    slider.addEventListener('input', () => {
      editor.set(sample.index, Number(slider.value));
      paint();
    });
    slider.addEventListener('change', () => {
      status.textContent = `Muestra ${zero(sample.index, 3)} ajustada a ${signed(editor.values[sample.index])}.`;
    });
    $('#undo-sample').addEventListener('click', () => {
      if (pointer === null && editor.undo()) {
        paint();
        status.textContent = 'Se deshizo la última edición de muestra.';
      }
    });
    $('#reset-sample').addEventListener('click', () => {
      if (pointer !== null || !editor.changed) return;
      editor.reset();
      paint();
      status.textContent = 'Se restauraron los valores originales de las muestras.';
    });
    paint();
    return () => { if (pointer !== null) editor.cancel(); };
  }

  function analysisPage() {
    return `${page('analysis', 'Análisis', 'Compara lecturas fijas de sonoridad y un perfil de espectro entre dos versiones de demostración.', {
      label: 'Datos de análisis de ejemplo', name: 'Comparación de másteres', detail: 'Datos fijos de sonoridad y espectro',
      specs: [['Versiones', zero(versions.length)]],
    })}
      <div class="analysis-console">
        <section class="panel" aria-label="Lecturas de versiones">
          ${panel('Lecturas de versiones', 'Valores de ejemplo')}
          <div class="sub-toolbar" role="group" aria-label="Versión">
            ${versions.map((version, i) => `<button class="control" data-version="${i}">${version.name}</button>`).join('')}
          </div>
          <dl class="meter-strip" id="analysis-readings"></dl>
        </section>
        <section class="panel" aria-label="Perfil de espectro">
          ${panel('Perfil de espectro', 'Datos estáticos de ejemplo')}
          <div class="spectrum-stage">
            <div class="spectrum-scale" aria-hidden="true"><span>0 dB</span><span>−20</span><span>−40</span><span>−60</span></div>
            <div class="spectrum" id="spectrum" aria-hidden="true"></div>
            <div class="spectrum-axis" aria-hidden="true"><span>25 Hz</span><span>100</span><span>500</span><span>2 kHz</span><span>10 kHz</span></div>
          </div>
          <p class="panel-note">El perfil ilustra la disposición. No se genera a partir del sonido.</p>
        </section>
      </div>`;
  }

  function editorStep(route, title, description, panels) {
    const workbenchFirst = ['hot-cues-grid', 'restoration'].includes(route);
    const heading = workbenchFirst
      ? `<h1 id="${route}" tabindex="-1" class="visually-hidden">${title}</h1>`
      : page(route, title, description, {
        label: 'Origen seleccionado', name: track().title, detail: `${track().artist} · ${track().type}`,
        specs: [['Tempo', `${track().bpm} BPM`], ['Tonalidad', track().key]],
      });
    const toolbar = workbenchFirst
      ? `<span id="layout-status" role="status" aria-live="polite" tabindex="-1" class="visually-hidden"></span>`
      : `<div class="layout-toolbar">
        <strong>Diseño</strong>
        <span id="layout-status" role="status" aria-live="polite" tabindex="-1"></span>
        <button type="button" id="save-layout" class="control">Guardar diseño</button>
        <button type="button" id="reset-layout" class="control">Restablecer diseño</button>
      </div>`;
    return `<div class="editor-step" data-editor-step="${route}">${heading}${toolbar}
      <div class="editor-board" data-editor-board>${panels}</div></div>`;
  }

  function sourceCheckPage() {
    return `<div class="editor-step source-check-step">
      <div class="source-library-stage">
      <section class="panel source-file-table-panel" aria-labelledby="source-file-table-title">
        <header class="source-table-heading"><div><p class="eyebrow">COMPROBACIÓN DE ORIGEN · DEMOSTRACIÓN SINTÉTICA</p><h2 id="source-file-table-title">Archivos de la carpeta seleccionada</h2></div><span id="source-file-count" class="source-file-count" role="status" aria-live="polite"></span></header>
        <label class="source-file-search-label" for="source-file-search">Buscar artista, título o nombre de archivo</label>
        <input id="source-file-search" type="search" autocomplete="off" placeholder="Buscar en esta carpeta">
        <div class="source-table-wrap"><table id="source-file-table" aria-label="Archivos sintéticos de Música"><thead><tr><th scope="col">Artista</th><th scope="col">Título</th><th scope="col">Nombre de archivo</th><th scope="col">Comprobación de origen</th></tr></thead><tbody id="source-file-table-body"></tbody></table></div>
      </section>
      <section id="source-preview-panel" class="panel source-preview-panel" aria-label="Previsualización del archivo seleccionado"></section>
      </div>
      <div class="spek-toolbar" aria-label="Barra de herramientas de Comprobación de origen">
        <div class="spek-toolbar-actions"><button type="button" class="spek-toolbar-action" aria-label="Abrir archivo">Abrir</button><button type="button" class="spek-toolbar-action" aria-label="Guardar análisis">Guardar</button><button type="button" class="spek-toolbar-action" aria-label="Ayuda">Ayuda</button></div>
        <span class="spek-toolbar-title">Spek</span>
        <div class="spek-toolbar-mode-switch" role="group" aria-label="Modo de comprobación de origen">
          <button type="button" data-source-mode="spek" aria-pressed="true">Spek</button>
          <button type="button" data-source-mode="fakin" aria-pressed="false">Fakin' The Funk</button>
        </div>
      </div>
      <section id="fakin-library-view" class="fakin-library-view" aria-label="Biblioteca sintética de Fakin' The Funk" hidden>
        <div class="fakin-toolbar" role="toolbar" aria-label="Herramientas de Fakin The Funk">
          <button type="button" aria-label="Abrir carpeta (no disponible en la demostración)" disabled>▱</button><button type="button" aria-label="Analizar (no disponible en la demostración)" disabled>▥</button><button type="button" aria-label="Limpiar lista (no disponible en la demostración)" disabled>✕</button><button type="button" aria-label="Guardar lista (no disponible en la demostración)" disabled>▣</button>
          <button type="button" class="fakin-quality-Poor" data-fakin-filter="Poor" aria-label="Deficiente: filtrar">${fakinThumb}</button><button type="button" class="fakin-quality-Review" data-fakin-filter="Review" aria-label="Revisar: filtrar">☞</button><button type="button" class="fakin-quality-Healthy" data-fakin-filter="Healthy" aria-label="Correcto: filtrar">${fakinThumb}</button><button type="button" class="fakin-quality-unknown" data-fakin-filter="all" aria-label="Sin analizar y todos los estados: mostrar todos">☝</button>
          <span class="fakin-toolbar-note">Demostración sintética · sin conexión</span>
        </div>
        <header class="fakin-library-header"><div><p class="fakin-eyebrow">FAKIN' THE FUNK · DEMOSTRACIÓN SINTÉTICA</p><h2>Biblioteca</h2></div><label for="fakin-file-search">Buscar</label><input id="fakin-file-search" type="search" autocomplete="off" placeholder="Artista, título o archivo"><label for="fakin-quality-filter">Estado · Calidad</label><select id="fakin-quality-filter"><option value="all">Todos los estados</option><option value="Healthy">Correcto</option><option value="Review">Revisar</option><option value="Poor">Deficiente</option></select></header>
        <div class="fakin-library-workspace">
          <nav class="fakin-folder-tree" aria-label="Carpetas de música"><h3>Carpetas</h3><p>Ruta actual: <strong id="fakin-folder-current">Música</strong></p>${sourceFolders.map((folder) => `<button type="button" data-fakin-folder="${folder.id}" aria-current="${folder.id === sourceFolderId ? 'location' : 'false'}">${folder.name}</button>`).join('')}</nav>
          <div class="fakin-table-wrap"><table class="fakin-file-table"><colgroup>${fakinColumns.map(() => '<col>').join('')}</colgroup><thead><tr>${fakinColumns.map((label, index) => `<th scope="col"><span>${label}</span><button type="button" role="separator" aria-orientation="vertical" class="fakin-column-resizer" data-fakin-resize="${index}" aria-label="Cambiar ancho de ${label}" aria-valuemin="72" aria-valuemax="520" aria-valuenow="${fakinColumnWidths[index]}" title="Cambiar ancho de ${label}"></button>`).join('')}</tr></thead><tbody id="fakin-file-table-body"></tbody></table></div>
        </div>
        <div class="fakin-player" role="group" aria-label="Reproductor sintético, solo visual, sin audio">
          <div class="fakin-player-timeline" aria-hidden="true"><span></span></div>
          <div class="fakin-player-content"><div class="fakin-player-transport"><div class="fakin-player-times">+00:00:00 <span>−00:00:00</span></div><div class="fakin-player-buttons"><button type="button" data-fakin-transport="previous" aria-label="Anterior">◀Ⅰ</button><button type="button" data-fakin-transport="stop" aria-label="Detener">■</button><button type="button" data-fakin-transport="play" aria-label="Reproducir simulación" aria-pressed="false">▶</button><button type="button" data-fakin-transport="next" aria-label="Siguiente">Ⅰ▶</button></div></div><div id="fakin-player-info" class="fakin-player-info">Solo visual, sin audio</div></div>
        </div>
      </section>
      <div data-source-check-react-root></div>
    </div>`;
  }

  // RX 11 names and observed controls are inventory evidence, not an RX 12 specification.
  const rxGroups = {
    Repair: ['Ambience Match', 'Breath Control', 'Center Extract', 'De-bleed', 'De-click', 'De-clip', 'De-crackle', 'De-esser', 'De-hum', 'De-plosive', 'De-reverb', 'De-rustle', 'De-wind', 'Deconstruct', 'Dialogue Contour', 'Dialogue Isolate', 'Guitar De-noise', 'Interpolate', 'Mouth De-click', 'Music Rebalance', 'Spectral De-noise', 'Spectral Recovery', 'Spectral Repair', 'Voice De-noise', 'Wow & Flutter'],
    Utility: ['Channel Azimuth', 'Dither', 'EQ', 'EQ Match', 'Fade', 'Gain', 'Leveler', 'Loudness', 'Loudness Optimize', 'Channel Mix', 'Normalize', 'Channel Phase', 'Plug-in', 'Resample', 'Signal Generator', 'Streaming Preview', 'Time & Pitch', 'Pitch Contour/Variable Pitch', 'Variable Time'],
    Measurements: ['Find Similar', 'Markers and Regions', 'Spectrum Analyzer', 'Waveform Statistics'],
  };
  // Values are recorded observations; constraints and processing behavior are not verified.
  const rxControls = {
    'Breath Control': [['Sensitivity', '60'], ['Target level (dBFS)', '-30']],
    'Center Extract': [['Reduction strength', '1'], ['Artifact smoothing', '5'], ['Dry mix (%)', '0']],
    'De-bleed': [['Reduction strength', '1'], ['Artifact smoothing', '5']],
    'Interpolate': [['Quality (samples)', '200']],
    'Mouth De-click': [['Sensitivity', '3'], ['Frequency skew', '0.8'], ['Click widening (ms)', '5']],
    'Voice De-noise': [['Threshold (dB)', '-4.5'], ['Reduction (dB)', '0.8']],
    'Wow & Flutter': [['Sensitivity', '5']],
    'Ambience Match': [['Ambience threshold (dB)', '-12'], ['Gain (dB)', '0']],
    'EQ': [['Frequency (Hz)', '101'], ['Gain (dB)', '0.2'], ['Q', '1.4']],
  };
  const rxState = { module: 'Mouth De-click', values: {}, history: [], preview: false, repairMode: 'Partials + Noise', dialogueExpanded: false };

  // RX 11 empty-session observations. Ranges and alternate menu choices were not captured.
  const rxCapturedPanels = {
    'De-click': {
      menu: ['Algorithm', 'Multi-band (random clicks)'],
      sliders: [['Sensitivity', '0.7', '7%'], ['Frequency skew', '0.0', '50%'], ['Click widening [ms]', '0.0', '0%']],
      residual: 'Output clicks only',
    },
    'De-crackle': {
      menu: ['Quality', 'High'],
      sliders: [['Strength', '5.0', '50%'], ['Amplitude skew', '0.0', '50%']],
      residual: 'Output crackle only',
    },
  };

  function rxCapturedPanel(panel) {
    const sliders = panel.sliders.map(([label, value, position]) => `<div class="rx-captured-slider"><span>${label}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div>`).join('');
    return `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button type="button" disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body"><label class="rx-captured-menu">${panel.menu[0]}<select disabled><option>${panel.menu[1]}</option></select></label><div class="rx-captured-grid">${sliders}</div></div><div class="rx-captured-footer"><button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button><button disabled>Compare</button><label><input type="checkbox" disabled> ${panel.residual}</label><button disabled>Render</button></div>`;
  }

  function rxSpectralPanel() {
    const slider = (name, value, position) => `<div class="rx-captured-slider"><span>${name}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div>`;
    const toggle = (name, checked = false) => `<label><input type="checkbox" disabled ${checked ? 'checked' : ''}> ${name}</label>`;
    const header = `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button type="button" disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div>`;
    if (rxState.module === 'Spectral De-noise') {
      return `${header}<div class="rx-captured-body rx-spectral"><div class="rx-spectral-top"><button disabled>Learn</button>${toggle('Adaptive mode')}${slider('Learn time [s]', '1.5', '23%')}</div><div class="rx-spectral-legend">Input &nbsp; Output &nbsp; <span>Noise profile</span> &nbsp; Residual noise &nbsp; Curve</div><div class="rx-spectral-layout"><div class="rx-spectral-graph" role="img" aria-label="Gráfico ilustrativo vacío; sin datos de audio"><span>dB</span><small>50 &nbsp; 100 &nbsp; 200 &nbsp; 500 &nbsp; 1k &nbsp; 2k &nbsp; 5k &nbsp; 10k Hz</small></div><div class="rx-spectral-levels">${slider('Threshold', '-3.4', '22%')}${slider('Reduction', '8.1', '20%')}</div></div><div class="rx-captured-grid rx-spectral-settings">${slider('Quality · Fast A B C D Best', 'D', '100%')}${slider('Artifact control · Musical noise / Gating', '7.0', '70%')}${slider('Smoothing', '0.0', '0%')}${toggle('Reduction curve', true)}<button disabled>Reset</button><button disabled>Advanced settings</button></div></div><div class="rx-captured-footer"><button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button><button disabled>Compare</button>${toggle('Output noise only')}<button disabled>Render</button></div>`;
    }
    const mode = rxState.repairMode;
    const modes = ['Attenuate', 'Replace', 'Pattern', 'Partials + Noise'];
    const tabs = modes.map(name => `<button type="button" data-rx-repair-mode="${name}" aria-pressed="${name === mode}">${name}</button>`).join('');
    const first = mode === 'Attenuate' ? '54' : '100';
    const second = mode === 'Pattern' ? slider('Pattern search range [s]', '4.0', '36%') : slider('Before/after weighting', '0.0', '50%');
    const extra = mode === 'Attenuate' ? `${slider('Strength', '0.9', '22%')}<div>Direction of interpolation<br>Horizontal &nbsp; Vertical &nbsp; 2D</div>` : mode === 'Partials + Noise' ? slider('Harmonic sensitivity', '0.3', '30%') : '';
    return `${header}<div class="rx-captured-body rx-repair"><div class="rx-repair-tabs" aria-label="Spectral Repair modes">${tabs}</div><div class="rx-repair-fields"><label class="rx-captured-menu">Bands<select disabled><option>${mode === 'Attenuate' ? '128' : '512'}</option></select></label>${toggle('Multi-resolution')}<div class="rx-captured-grid">${slider('Surrounding region length [%]', first, '45%')}${second}${extra}</div></div></div><div class="rx-captured-footer"><button disabled>Compare</button>${mode === 'Partials + Noise' ? toggle('Test harmonic sensitivity') : ''}<button disabled>Render</button></div>`;
  }

  // Observed in the RX 11 empty session; layout is illustrative where no screenshot was captured.
  function rxObservedUtilityPanel(name) {
    const field = (label, value) => `<div class="rx-captured-slider"><span>${label}</span><div><output>${value}</output></div></div>`;
    const toggle = (label, checked = false) => `<label><input type="checkbox" disabled ${checked ? 'checked' : ''}> ${label}</label>`;
    const choices = (legend, labels, selected) => `<fieldset disabled><legend>${legend}</legend>${labels.map(label => `<label><input type="radio" disabled ${label === selected ? 'checked' : ''}> ${label}</label>`).join(' ')}</fieldset>`;
    const header = `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio. Distribución aproximada.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div>`;
    let body = '';
    if (name === 'Spectral Recovery') {
      body = `<button disabled>Learn</button> ${toggle('Spectral patching', true)}<div class="rx-spectral-graph" role="img" aria-label="Gráfico ilustrativo vacío; sin datos de audio"><span>dB</span><small>100 &nbsp; 1k &nbsp; 10k Hz</small></div><div class="rx-captured-grid">${field('Low frequency gain', '0')}${field('High frequency gain', '0')}${field('Low frequency [Hz]', '21.5332')}${field('High frequency [Hz]', '7622.754')}</div>`;
    } else if (name === 'Voice De-noise') {
      body = `<button disabled>Learn</button><div class="rx-spectral-graph" role="img" aria-label="Gráfico ilustrativo vacío; sin datos de audio"><span>dB</span><small>100 &nbsp; 1k &nbsp; 10k Hz</small></div><p>Input &nbsp; Output &nbsp; Threshold</p><div class="rx-captured-grid">${field('Threshold [dB]', '-4.5')}${field('Reduction [dB]', '0.8')}</div>${toggle('Adaptive mode')}${choices('Optimize for:', ['Dialogue', 'Music'], 'Music')}${choices('Filter type:', ['Surgical', 'Gentle'], 'Surgical')}`;
    } else if (name === 'Wow & Flutter') {
      body = `<div>Wow &nbsp; Flutter</div>${choices('Wow rate:', ['Fast', 'Medium', 'Slow'], 'Medium')}<div class="rx-captured-grid">${field('Sensitivity', '5')}${field('Center global pitch to [Hz]', '440.00')}</div>${toggle('Center global pitch to')}${toggle('Display wow')}`;
    } else {
      body = `<h4>Delay</h4><div class="rx-captured-grid">${field('Left [samples / ms]', '0.0')}${field('Right [samples / ms]', '0.0')}</div><h4>Level</h4><div class="rx-captured-grid">${field('L [dB]', '0')}${field('R [dB]', '0')}</div><p>${toggle('Adaptive azimuth alignment')} &nbsp; ${toggle('Adaptive matching')}</p><button disabled>Learn</button>`;
    }
    const preview = name === 'Wow & Flutter' ? '' : '<button disabled>Preview</button><button disabled>Bypass</button>';
    return `${header}<div class="rx-captured-body">${body}</div><div class="rx-captured-footer">${preview}<button disabled>Queue</button><button disabled>Apply</button></div>`;
  }

  // Screenshot and accessibility observations from RX 11 with no audio loaded.
  function rxPriorityPanel(name) {
    const field = (label, value, position = '50%') => `<div class="rx-captured-slider"><span>${label}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div>`;
    const toggle = (label, checked = false) => `<label><input type="checkbox" disabled ${checked ? 'checked' : ''}> ${label}</label>`;
    const menu = (label, value) => `<label class="rx-captured-menu">${label}<select disabled><option>${value}</option></select></label>`;
    const choices = (label, values, selected) => `<fieldset disabled><legend>${label}</legend>${values.map(v => `<label><input type="radio" disabled ${v === selected ? 'checked' : ''}> ${v}</label>`).join(' ')}</fieldset>`;
    const graph = (legend, scale) => `<div class="rx-spectral-legend">${legend}</div><div class="rx-spectral-graph" role="img" aria-label="Gráfico ilustrativo vacío; sin datos de audio"><span>dB</span><small>${scale}</small></div>`;
    let body = '', residual = '';
    if (name === 'Breath Control') {
      body = `${choices('Mode', ['Gain', 'Target'], 'Target')}<div class="rx-captured-grid">${field('Target level [dBFS]', '-30.0', '33%')}<div><span>Gain reduction</span><output>0.0</output></div>${field('Sensitivity', '60.0', '40%')}</div>${toggle('Output breaths only')}`;
    } else if (name === 'Center Extract') {
      body = `${choices('Extraction', ['Keep center', 'Keep sides'], 'Keep center')}${menu('Algorithm', '')}${field('Reduction strength', '1.0')}<div class="rx-captured-grid">${field('Artifact smoothing', '5.0')}${field('Dry mix [%]', '0', '0%')}</div>`;
    } else if (name === 'De-bleed') {
      body = `<div class="rx-captured-grid">${menu('Select bleed source track:', '')}<div>Active track:</div></div><h4>Bleed profile:</h4><button disabled>Learn</button><div class="rx-spectral-graph rx-ambience-empty">Track bleed relationship has not been learned for the selected files. Select a bleed source track that is time-aligned with the bleed present in your active track and click Learn.</div><div class="rx-captured-grid">${field('Reduction strength', '1.0', '35%')}${field('Artifact smoothing', '5.0', '35%')}</div>`;
    } else if (name === 'Mouth De-click') {
      body = `${field('Sensitivity', '3.0', '30%')}<div class="rx-captured-grid"><div>${field('Frequency skew', '0.8', '55%')}<div>LF &nbsp; HF</div></div>${field('Click widening [ms]', '5.0', '100%')}</div>`;
      residual = toggle('Output clicks only');
    } else if (name === 'De-clip') {
      body = `<div class="rx-captured-grid"><div><h4>Threshold [dB]</h4>${field('Positive', '-0.1')}${field('Negative', '-0.1')}<button disabled>Suggest</button></div><div>${menu('Quality', 'High')}${field('Makeup gain [dB]', '-1.0')}${toggle('Post-limiter', true)}</div></div>`;
    } else if (name === 'De-esser') {
      body = `${choices('Algorithm', ['Classic', 'Spectral'], 'Classic')}<div class="rx-captured-grid">${field('Threshold [dB]', '-6.0')}${field('Cutoff freq [Hz]', '2500')}${choices('Speed', ['Fast', 'Slow'], 'Fast')}${field('Spectral shaping [%]', '50')}${field('Spectral tilt', '0')}</div>${toggle('Absolute')}`;
      residual = toggle('Output ess only');
    } else if (name === 'De-hum') {
      body = `<button disabled>Learn</button> ${toggle('Adaptive mode', true)} ${choices('Filter type:', ['Dynamic', 'Static'], 'Dynamic')}${graph('', '20 &nbsp; 50 &nbsp; 100 &nbsp; 500 &nbsp; 650 &nbsp; 1k &nbsp; 10k Hz')}<div class="rx-captured-grid">${field('Sensitivity', '6.5')}${field('Bands', '230')}${field('Filter Q', '1000')}</div>`;
    } else if (name === 'De-reverb') {
      body = `<button disabled>Learn</button>${graph('Input &nbsp; Output &nbsp; Boost / reduction', '4 &nbsp; 3 &nbsp; 2 &nbsp; 1 sec')}<div class="rx-captured-grid">${field('Reduction', '7.4')}<div><h4>Reverb Profile</h4><div class="rx-captured-grid">${field('Low', '2.4')}${field('Low-mid', '6.0')}${field('High-mid', '6.1')}${field('High', '6.0')}</div>${field('Tail length [s]', '1.0')}</div>${field('Artifact smoothing', '9.0')}${toggle('Enhance dry signal')}</div>`;
      residual = toggle('Output reverb only');
    } else if (name === 'Dither') {
      body = `<div class="rx-captured-grid"><div>${menu('New bit depth', '24')}${menu('Noise shaping', 'None')}${menu('Dither amount', 'Normal')}${menu('Auto-blanking', 'When quantized')}<p>${toggle('Limit noise peaks')}</p>${toggle('Suppress harmonics')}</div><div>${graph('White TPDF dither &nbsp; iZotope MBIT+', '100 &nbsp; 1k &nbsp; 10k Hz')}</div></div>`;
    } else if (name === 'De-plosive') {
      body = `${field('Sensitivity', '7.0', '70%')}<div class="rx-captured-grid">${field('Strength', '3.5', '35%')}${field('Frequency limit [Hz]', '120', '16%')}</div>`;
    } else if (name === 'De-rustle') {
      body = `${field('Reduction strength', '1.1', '11%')}${field('Ambience preservation [%]', '90', '90%')}${menu('Separation algorithm', 'Advanced joint-channel')}`;
    } else if (name === 'De-wind') {
      body = `<div class="rx-captured-grid">${field('Reduction', '3.0', '30%')}<div>${field('Crossover frequency [Hz]', '1000', '65%')}${field('Fundamental recovery', '5.0')}${field('Artifact smoothing', '5.0')}</div></div>`;
    } else if (name === 'Deconstruct') {
      body = `<div class="rx-captured-grid">${field('Tonal gain [dB]', '0')}${field('Noisy gain [dB]', '0')}${field('Transient gain [dB]', '0')}</div>${toggle('Separate transients')}${field('Tonal/noisy balance', '0.0')}${field('Artifact smoothing', '5.0')}`;
    } else if (name === 'Dialogue Isolate') {
      body = `<div class="rx-captured-grid">${field('Voice', '0.0 dB')}${field('Reverb', '0.0 dB')}${field('Noise', '0.0 dB')}</div>${field('Sensitivity', '5.0')}${menu('Quality', 'Best / Offline')}<button type="button" data-rx-dialogue-expand aria-expanded="${rxState.dialogueExpanded}">${rxState.dialogueExpanded ? 'Collapse' : 'Expand'}</button>${rxState.dialogueExpanded ? `<div class="rx-spectral-graph" role="img" aria-label="Illustrative crossover graph; no audio"><span>Crossover 1: 300 Hz · Crossover 2: 2500 Hz · Crossover 3: 8000 Hz</span><small>Low 100 &nbsp; Low Mid 100 &nbsp; High Mid 100 &nbsp; High 100</small></div>` : ''}`;
    } else if (name === 'Dialogue Contour') {
      body = `<div class="rx-spectral-graph">In editor, select dialogue to be edited.</div><div class="rx-captured-grid">${field('Pitch', '+6.0')}${field('Formant', '+7.8')}${field('Variation', '0.0')}${field('Curve smoothing', '0.00')}${field('Formant scaling', '0.07')}</div><button disabled>Reset curve</button>`;
    } else if (name === 'Ambience Match') {
      body = `<div class="rx-captured-grid"><div><button disabled>Learn</button>${field('Ambience threshold [dB]', '-12', '80%')}</div>${choices('Ambience type:', ['Static', 'Complex'], 'Complex')}</div><div class="rx-spectral-graph rx-ambience-empty">Click the Learn button to capture the selected audio&#39;s ambience</div><div class="rx-captured-grid">${field('Movement', '10.0', '100%')}${field('Randomness', '0.0')}${field('Gain [dB]', '0.0')}${toggle('Output ambience only', true)}</div>`;
    } else if (name === 'Music Rebalance') {
      body = `<div class="rx-rebalance">${[['Vocal', '0.0', '#168bff'], ['Bass', '-2.0', '#00b9bc'], ['Drums', '0.0', '#8457d5'], ['Other', '0.0', '#a5e4ec']].map(([label, gain, color]) => `<section class="rx-rebalance-channel" style="--channel-color:${color}"><h4>${label}</h4><div class="rx-rebalance-fader" aria-hidden="true"><i></i></div><div><button disabled aria-label="Mute ${label}">M</button> <button disabled aria-label="Solo ${label}">S</button></div><output>${gain} dB</output><p>Sensitivity <output>50</output></p></section>`).join('')}</div>${menu('Quality', 'Best')}`;
    } else if (name === 'Guitar De-noise') {
      body = `<div class="rx-captured-grid"><section><h4>Amp</h4>${field('Sensitivity', '5.0')}${field('Resolution', '128')}<button disabled>Learn</button><p>Amp noise profile not learned</p></section><section><h4>Squeak</h4>${field('Sensitivity', '3.0')}${field('Reduction', '4.0')}${choices('Duration', ['Short', 'Long'], 'Short')}</section><section><h4>Pick</h4>${field('Sensitivity', '5.0')}${field('Reduction', '5.0')}${field('Attack', '1.0')}</section></div>`;
    }
    return `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio. Distribución aproximada.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body rx-priority">${body}</div><div class="rx-captured-footer"><button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button>${name === 'De-bleed' ? '' : '<button disabled>Compare</button>'}${residual}${name === 'Music Rebalance' ? '<button disabled>Stem split</button>' : ''}<button disabled>Render</button></div>`;
  }

  // RX 11 empty-session screenshot and accessibility observations, not factory defaults.
  function rxSingleSliderPanel(name) {
    const panels = {
      'Interpolate': ['Quality', '200', '50%', false],
      'Gain': ['Gain [dB]', '0.20', '59%', true],
      'Normalize': ['Target peak level [dBFS]', '-0.01', '98%', false],
    };
    const [label, value, position, preview] = panels[name];
    const help = name === 'Interpolate' ? ' title="Quality (samples)"' : '';
    return `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body"><div class="rx-captured-slider"${help}><span>${label}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div></div><div class="rx-captured-footer">${preview ? '<button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button>' : ''}<button disabled>Compare</button><button disabled>Render</button></div>`;
  }

  // RX 11 empty-session windows; values and availability can depend on the session.
  function rxObservedMeasurements(name) {
    let body;
    if (name === 'Markers and Regions') {
      body = `<div class="rx-measure-head"><span aria-hidden="true">⚑</span><input type="search" placeholder="Search" aria-label="Search" disabled><button disabled aria-label="Help">?</button></div><div class="rx-measure-table"><div class="rx-marker-columns"><span>□</span><span>Name</span><span>Start</span><span>End</span><span>Length</span><span>Comment</span></div><div class="rx-marker-empty" aria-label="Empty markers list"></div></div><div class="rx-captured-footer"><button disabled>Add</button><button disabled>Remove selected</button><button disabled>Export Marker File</button><button disabled>Import Marker File</button></div>`;
    } else if (name === 'Spectrum Analyzer') {
      body = `<div class="rx-measure-head"><span aria-hidden="true">∿</span><button disabled aria-label="Settings">⚙</button><button disabled aria-label="Help">?</button></div><div class="rx-captured-body"><p>Start &nbsp; <output>00:00:00.000</output> &nbsp; End &nbsp; <output>00:00:00.000</output></p><div class="rx-spectrum-empty" role="img" aria-label="Empty spectrum graph, no audio"><span>dB &nbsp; 20 &nbsp; 40 &nbsp; 60 &nbsp; 80 &nbsp; 100 &nbsp; 120</span></div><p>50 &nbsp; 100 &nbsp; 200 &nbsp; 500 &nbsp; 1k &nbsp; 2k &nbsp; 5k &nbsp; 10k &nbsp; Hz</p></div>`;
    } else {
      const labels = ['True peak level', 'Sample peak level', 'Max. RMS level', 'Min. RMS level', 'Total RMS level', 'Possibly clipped samples', 'DC offset', 'Max. momentary loudness', 'Max. short-term loudness', 'Integrated loudness', 'Loudness range (LRA)'];
      body = `<div class="rx-measure-head"><span aria-hidden="true">▥</span><button disabled aria-label="Options">⚙</button><button disabled aria-label="Help">?</button></div><div class="rx-statistics"><div class="rx-stat-label">Mono</div>${labels.map(label => `<div class="rx-stat-row"><span>${label}</span><output aria-label="${label}: no measurement"></output></div>`).join('')}<p>Make a selection to compute statistics</p></div>`;
    }
    return `<p class="rx-captured-note">RX 11 · sesión vacía observada; ilustración sin audio.</p>${body}`;
  }

  function rxModuleDetails() {
    if (rxState.module === 'Find Similar') return rxObservedFindSimilar();
    if (rxState.module === 'Plug-in') return rxObservedPlugin();
    if (['Markers and Regions', 'Spectrum Analyzer', 'Waveform Statistics'].includes(rxState.module)) return rxObservedMeasurements(rxState.module);
    if (['EQ', 'EQ Match', 'Streaming Preview', 'Pitch Contour/Variable Pitch', 'Variable Time'].includes(rxState.module)) return rxObservedEqVariable(rxState.module);
    if (['Signal Generator', 'Time & Pitch'].includes(rxState.module)) return rxObservedSignalTime(rxState.module);
    if (['Channel Mix', 'Loudness'].includes(rxState.module)) return rxObservedMixLoudness(rxState.module);
    if (['Leveler', 'Loudness Optimize'].includes(rxState.module)) return rxObservedLevelUtilities(rxState.module);
    if (['Fade', 'Resample', 'Channel Phase'].includes(rxState.module)) return rxObservedThreeUtilities(rxState.module);
    if (['Interpolate', 'Gain', 'Normalize'].includes(rxState.module)) return rxSingleSliderPanel(rxState.module);
    if (['Breath Control', 'Center Extract', 'De-bleed', 'Mouth De-click', 'De-clip', 'De-esser', 'De-hum', 'De-reverb', 'Dither', 'De-plosive', 'De-rustle', 'De-wind', 'Deconstruct', 'Dialogue Isolate', 'Dialogue Contour', 'Guitar De-noise', 'Ambience Match', 'Music Rebalance'].includes(rxState.module)) return rxPriorityPanel(rxState.module);
    if (['Spectral Recovery', 'Voice De-noise', 'Wow & Flutter', 'Channel Azimuth'].includes(rxState.module)) return rxObservedUtilityPanel(rxState.module);
    if (rxState.module === 'Spectral De-noise' || rxState.module === 'Spectral Repair') return rxSpectralPanel();
    if (rxCapturedPanels[rxState.module]) return rxCapturedPanel(rxCapturedPanels[rxState.module]);
    const entries = rxControls[rxState.module];
    const fields = entries ? entries.map(([name, value], index) => {
      const current = rxState.values[rxState.module]?.[index] ?? value;
      return `<label class="rx-param"><span>${name}</span><input type="number" step="any" data-rx-param="${index}" value="${current}"></label>`;
    }).join('') : '<p class="rx-unverified">Controles específicos no verificados; no se inventan parámetros.</p>';
    return `<h3>${rxState.module}</h3><p>Controles observados en RX 11 · valores de demostración, no recomendaciones.</p>${fields}`;
  }

  // RX 11 dialog observed with the entire generated four-second signal selected.
  function rxObservedFindSimilar() {
    return `<p class="rx-captured-note">RX 11 · selección sintética observada; ilustración sin búsqueda ni audio. El valor no implica un ajuste predeterminado.</p><div class="rx-measure-head"><span aria-hidden="true">∿</span><button disabled aria-label="Help">?</button></div><div class="rx-captured-body rx-find-similar"><div class="rx-captured-slider"><span>Similarity</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:50%"></i></span><output>0,5</output></div></div></div><div class="rx-captured-footer"><button disabled>Find previous</button><button disabled>Find next</button><button disabled>Find all</button><button disabled>Add Markers</button></div>`;
  }

  // One installed AUFilter instance observed in an empty RX 11 session, not a default.
  function rxObservedPlugin() {
    return `<p class="rx-captured-note">RX 11 · ejemplo observado con AUFilter; ilustración sin audio. Los plug-ins instalados pueden variar.</p><div class="rx-captured-head"><span aria-hidden="true">♧</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body"><p><button disabled>Select plug-in ▸</button> &nbsp; AUFilter</p><div class="rx-plugin-filter" role="img" aria-label="Illustrative AUFilter graph, no audio"><strong>Filtro</strong><div class="rx-plugin-grid"><span>20 dB<br><br>10 dB<br><br>0 dB<br><br>−10 dB<br><br>−20 dB</span><div class="rx-plugin-line">●　　　　●　　　●　　●　　●</div></div><small>6 Hz &nbsp; 12 &nbsp; 24 &nbsp; 48 &nbsp; 96 &nbsp; 192 &nbsp; 384 &nbsp; 768 &nbsp; 1,5 k &nbsp; 3,1 k &nbsp; 6,1 k &nbsp; 12,3 k &nbsp; 21,8 k</small></div><p>AUFilter finished loading (0 ms)</p></div><div class="rx-captured-footer"><button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button><button disabled>Compare</button><button disabled>Render</button></div>`;
  }

  // Empty-session observations; values may reflect retained RX state, not defaults.
  function rxObservedEqVariable(name) {
    const slider = (label, value, position) => `<div class="rx-captured-slider"><span>${label}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div>`;
    let body;
    if (name === 'EQ') {
      body = `<div class="rx-captured-grid"><span>Analog &nbsp; <strong>Digital</strong></span><label class="rx-captured-menu">Frequency precision <select disabled><option>12 Hz</option></select></label></div><div class="rx-spectral-graph" role="img" aria-label="Illustrative equalizer graph; no audio"><span>50 &nbsp; 100 &nbsp; 200 &nbsp; 500 &nbsp; 1k &nbsp; 2k &nbsp; 5k &nbsp; 10k Hz</span><small>① &nbsp; ② &nbsp; ③ &nbsp; ④ &nbsp; ⑤ &nbsp; ⑥ &nbsp; 0 dB</small></div><p>HP &nbsp; ${[1,2,3,4,5,6].map(n => `Band ${n}`).join(' &nbsp; ')} &nbsp; LP</p><div class="rx-captured-grid"><span>Low Shelf &nbsp; Bell &nbsp; High Shelf</span><span>101 Hz &nbsp; 0.2 dB &nbsp; 1.4<br>Freq &nbsp; Gain &nbsp; Q</span></div>`;
    } else if (name === 'EQ Match') {
      body = `<button disabled>Learn</button><div class="rx-spectral-graph" role="img" aria-label="Illustrative frequency graph; no audio"><span>0 &nbsp; −20 &nbsp; −40 &nbsp; −60 &nbsp; −80 &nbsp; −100 dB</span><small>100 &nbsp; 1k &nbsp; 10k Hz</small></div>${slider('Amount [%]', '100', '100%')}`;
    } else if (name === 'Streaming Preview') {
      body = `<div class="rx-captured-grid"><label>Playback loudness <output>-14 LUFS</output></label><label class="rx-captured-menu">Codec <select disabled><option>OGG</option></select></label><label class="rx-captured-menu">Quality <select disabled><option>96 kbps</option></select></label></div><p><label><input type="checkbox" disabled checked> Apply positive gain</label></p>`;
    } else {
      const pitch = name === 'Pitch Contour/Variable Pitch';
      body = `<div class="rx-spectral-graph" role="img" aria-label="Empty overview; no audio"></div><div class="rx-spectral-graph rx-ambience-empty">In editor, select audio to be edited.${pitch ? ' &nbsp; sem' : ''}</div>${slider('Curve smoothing', pitch ? '0.0' : '2.8', pitch ? '0%' : '28%')}<button disabled>Reset curve</button> ${pitch ? '<label><input type="checkbox" disabled> Preserve time</label>' : ''}<div class="rx-captured-grid">${slider('Pitch coherence', '1.0', '25%')}${slider('Transient sensitivity', '1.0', '40%')}</div>`;
    }
    const preview = name === 'EQ' ? '<button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button>' : '';
    return `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio. Distribución aproximada.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body">${body}</div><div class="rx-captured-footer">${preview}<button disabled>Compare</button><button disabled>Render</button></div>`;
  }

  // Values captured in an empty RX 11 session; they are not factory defaults.
  function rxObservedSignalTime(name) {
    const slider = (label, value, position) => `<div class="rx-captured-slider"><span>${label}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div>`;
    const signal = name === 'Signal Generator';
    const body = signal
      ? `<div class="rx-captured-grid"><section><p>Silence &nbsp; Tones &nbsp; Noise</p>${slider('DC offset [%]', '0', '50%')}</section><section><p>Pasting mode:</p>${['Replace', 'Insert', 'Mix', 'Modulate'].map(label => `<label><input type="radio" disabled ${label === 'Insert' ? 'checked' : ''}> ${label}</label><br>`).join('')}<p>Duration [s]: <output>5.0</output></p></section></div>`
      : `<div class="rx-captured-grid"><div>${slider('Stretch ratio [%]', '99.9', '50%')}${slider('Pitch shift [semitones]', '0.0', '50%')}</div><div><p>From BPM <output>134.87</output> &nbsp; To BPM <output>135.00</output></p><label class="rx-captured-menu">Algorithm <select disabled><option>Radius (best quality)</option></select></label></div></div><p><button disabled>Advanced settings</button></p>`;
    const footer = signal ? '<button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button><button disabled>Compare</button><button disabled>Render</button>' : '<button disabled>Compare</button><button disabled>Render</button>';
    return `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio. Distribución aproximada.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body">${body}</div><div class="rx-captured-footer">${footer}</div>`;
  }

  // Values are observations from one empty RX session, not factory defaults.
  function rxObservedMixLoudness(name) {
    const slider = (label, value, position) => `<div class="rx-captured-slider"><span>${label}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div>`;
    let body, footer;
    if (name === 'Channel Mix') {
      const channel = (label, left, right) => `<section><h4>${label}</h4><div class="rx-captured-grid">${[["L [%]", left], ["R [%]", right]].map(([side, value]) => `<div class="rx-rebalance-channel"><span>${side}</span><div class="rx-rebalance-fader" aria-hidden="true"><i style="bottom:${(Number(value) + 100) / 2}%"></i></div><output>${value}</output></div>`).join('')}</div></section>`;
      body = `<div class="rx-captured-grid">${channel('Left output mix', '-9', '0')}${channel('Right output mix', '0', '100')}</div>`;
      footer = '<button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button><button disabled>Compare</button><button disabled>Render</button>';
    } else {
      body = `<div class="rx-captured-grid"><section><h4>Target</h4>${slider('True peak [dBTP]', '0.0', '100%')}${slider('Integrated [LKFS]', '-8.2', '90%')}<label><input type="checkbox" disabled> Short-term [LKFS]</label>${slider('', '-18.0', '28%')}${slider('Tolerance [LU]', '2.0', '50%')}<label><input type="checkbox" disabled checked> Program loudness gate</label></section><section><h4>Measurement</h4>${['True peak', 'Integrated', 'Short-term', 'Momentary', 'LRA'].map(label => `<p>${label} &nbsp; —</p>`).join('')}</section></div>`;
      footer = '<button disabled>Compare</button><button disabled>Render</button>';
    }
    return `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio. Distribución aproximada.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body">${body}</div><div class="rx-captured-footer">${footer}</div>`;
  }

  // RX 11 empty-session screenshot and accessibility observations, not factory defaults.
  function rxObservedLevelUtilities(name) {
    const slider = (label, value, position) => `<div class="rx-captured-slider"><span>${label}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div>`;
    const check = (label) => `<label><input type="checkbox" disabled checked> ${label}</label>`;
    const leveler = name === 'Leveler';
    const body = leveler
      ? `<div class="rx-captured-grid"><span>Total RMS —</span><span>Max RMS —</span><span>Min RMS —</span></div><p>Optimize for: <label><input type="radio" disabled> Dialogue</label> <label><input type="radio" disabled checked> Music</label></p>${slider('Target level', '-28.0', '30%')}<div class="rx-captured-grid">${slider('Responsiveness', '2.0', '25%')}${slider('Preserve dynamics', '50', '50%')}<div>${check('Ess reduction [dB]')}${slider('', '5.2', '52%')}</div><div>${check('Breath control [dB]')}${slider('', '-16.0', '20%')}</div></div>`
      : `<div class="rx-captured-grid"><div><p>−% Measured</p><p>— Integrated LUFS</p>${slider('Boost [dB]', '0.0', '0%')}${slider('Threshold [dBFS]', '-8.3', '53%')}${slider('Ratio', '4.0:1', '50%')}${slider('Speed [ms]', '120', '50%')}<button disabled>Learn</button></div><div class="rx-spectral-graph" role="img" aria-label="Empty illustrative loudness graph; no audio"></div></div>`;
    const footer = leveler ? '<button disabled>Compare</button><button disabled>Set Clip Gain</button>' : '<button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button><button disabled>Compare</button><button disabled>Render</button>';
    return `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio. Distribución aproximada.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body">${body}</div><div class="rx-captured-footer">${footer}</div>`;
  }

  // RX 11 empty-session screenshots and accessibility values, not factory defaults.
  function rxObservedThreeUtilities(name) {
    const slider = (label, value, position) => `<div class="rx-captured-slider"><span>${label}</span><div><span class="rx-slider-track" aria-hidden="true"><i style="left:${position}"></i></span><output>${value}</output></div></div>`;
    const check = (label, checked = false) => `<label><input type="checkbox" disabled ${checked ? 'checked' : ''}> ${label}</label>`;
    let body, footer;
    if (name === 'Fade') {
      body = `<div class="rx-fade-layout"><fieldset disabled><label><input type="radio" disabled checked> Fade in</label><br><label><input type="radio" disabled> Fade out</label></fieldset><div class="rx-fade-curves" aria-label="Illustrative fade curve shapes">${[['Log','M 2 32 Q 30 30 38 2'],['Linear','M 2 32 L 38 2'],['Cosine','M 2 32 C 20 32 20 2 38 2'],['Equal Pwr','M 2 32 Q 6 4 38 2']].map(([label, path]) => `<div><svg viewBox="0 0 40 34" aria-hidden="true"><path d="${path}"/></svg><span>${label}</span></div>`).join('')}</div></div>`;
      footer = '<button disabled>Compare</button><button disabled>Render</button>';
    } else if (name === 'Resample') {
      body = `<div class="rx-captured-grid"><div><label class="rx-captured-menu">New sampling rate<select disabled><option>48000</option></select></label>${check('Change tag only')}${slider('Filter steepness', '32.0', '36%')}${slider('Cutoff shift', '0.96', '38%')}${slider('Pre-ringing', '1.00', '100%')}<p>${check('Post-limiter')}</p></div><div><div class="rx-spectral-legend">&quot;Ideal&quot; filter &nbsp; iZotope SRC &nbsp; Aliasing</div><div class="rx-spectral-graph rx-resample-graph" role="img" aria-label="Illustrative filter graph; no audio"><svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true"><path class="rx-ideal-filter" d="M 0 20 H 50 V 100"/><path class="rx-src-filter" d="M 0 20 H 37 C 45 20 48 42 50 100"/><path class="rx-aliasing" d="M 50 80 L 51 100"/></svg><span>dB</span><small>15k &nbsp; 20k &nbsp; 25k Hz</small></div></div></div>`;
      footer = '<button disabled>Render</button>';
    } else {
      body = `<button disabled>Suggest</button> ${check('Adaptive phase rotation', true)}<div class="rx-captured-grid">${slider('Left rotation [°]', '+90', '75%')}${slider('Right rotation [°]', '+90', '75%')}</div>`;
      footer = '<button disabled>Preview</button><button disabled>Bypass</button><button disabled>+</button><button disabled>Compare</button><button disabled>Render</button>';
    }
    return `<p class="rx-captured-note">RX 11 · estado observado; controles ilustrativos sin audio. Distribución aproximada.</p><div class="rx-captured-head"><span aria-hidden="true">✳</span><button disabled>Preset ▾ &nbsp; ☰</button><span aria-hidden="true">ⓘ</span></div><div class="rx-captured-body">${body}</div><div class="rx-captured-footer">${footer}</div>`;
  }

  // Synthetic silhouette only: these points do not represent or analyze audio.
  function rxSilhouette(seed) {
    const upper = [], lower = [];
    for (let i = 0; i <= 700; i += 1) {
      const t = i / 700;
      const grain = Math.abs(Math.sin(i * 12.989 + seed) * Math.sin(i * 2.233 + seed));
      const body = t < .12 ? .52 : t < .89 ? .9 : Math.max(.02, .9 * (1 - (t - .89) / .11));
      const dip = [0.22, 0.36, 0.47, 0.59].reduce((v, p) => v * (Math.abs(t - p) < .007 ? .38 : 1), 1);
      const amplitude = body * dip * (.72 + grain * .28) * 48;
      upper.push(`${(t * 1000).toFixed(1)},${(50 - amplitude).toFixed(1)}`);
      lower.unshift(`${(t * 1000).toFixed(1)},${(50 + amplitude).toFixed(1)}`);
    }
    return `<svg class="rx-silhouette" viewBox="0 0 1000 100" preserveAspectRatio="none" aria-hidden="true"><polygon points="${upper.concat(lower).join(' ')}"/></svg>`;
  }

  function rxWorkbench() {
    return `<section class="panel rx-workbench" data-panel-id="rx-workbench" data-default-span="12" aria-label="Banco de restauración sintético">
      <header class="rx-head panel-head"><div><strong>RX · RESTAURACIÓN</strong><span> Night Transit.wav · archivo sintético</span></div><span class="rx-badge">DEMO · SIN AUDIO</span></header>
      <p class="rx-disclaimer">Interfaz inspirada en observaciones de RX 11. No conecta iZotope ni procesa audio; cobertura y controles de RX 12 no verificados.</p>
      <div class="rx-grid"><div class="rx-editor">
        <div class="rx-overview" aria-label="Vista general sintética"><span>L<br>R</span><div class="rx-overview-wave">${rxSilhouette(49)}<i></i></div></div>
        <div class="rx-spectrogram" aria-label="Espectrograma estéreo sintético"><div class="rx-channels"><div><b>L</b>${rxSilhouette(49)}</div><div><b>R</b>${rxSilhouette(52)}</div><span class="rx-selection"></span></div><div class="rx-frequency"><span>dB &nbsp;&nbsp; 20 kHz</span><span>−4 &nbsp;&nbsp; 10 kHz</span><span>−10 &nbsp;&nbsp; 5 kHz</span><span>−20 &nbsp;&nbsp; 1 kHz</span><span>−∞ &nbsp;&nbsp; 0 Hz</span></div><div class="rx-color-scale" aria-hidden="true"></div></div>
        <div class="rx-time-ruler"><span>0:00</span><span>0:05</span><span>0:10</span><span>0:15</span><span>0:20</span><span>0:25</span><span>0:30</span><span>0:35</span><span>0:40</span></div>
        <div class="rx-tool-strip" role="toolbar" aria-label="Herramientas visuales RX">
          <div class="rx-tool-display" aria-hidden="true">◖ ━━━ ◉ &nbsp; ≋ &nbsp; ▤ &nbsp; ◯</div>
          <div class="rx-tool-zoom" aria-label="Zoom ilustrativo" aria-hidden="true">⊕ &nbsp;⊖ &nbsp;◌ &nbsp;⊕ &nbsp;⌕ &nbsp;✋</div>
          <div class="rx-tool-process"><span>□ Instant process</span><span class="rx-tool-select">De-click ▾</span></div>
          <div class="rx-tool-selection" aria-label="Herramientas de selección ilustrativas" aria-hidden="true">▣ &nbsp;▧ &nbsp;▱ &nbsp;◯ &nbsp;▨ &nbsp;✧ &nbsp;☰ &nbsp;♧ &nbsp;⌄ &nbsp;♧</div>
          <div class="rx-tool-range" aria-hidden="true">⊖ ━━━ ◉ ━━━ ⊕</div>
        </div>
        <div class="rx-bottom">
          <div class="rx-transport" role="group" aria-label="Transporte de demostración"><small>h:m:s.ms ▾</small><div class="rx-transport-line"><strong>00:00:00.000</strong><div class="rx-transport-buttons"><span aria-hidden="true">♧ ● |◀</span><button type="button" data-rx-preview aria-label="Vista previa visual" aria-pressed="false">▶</button><button type="button" data-rx-stop aria-label="Detener vista previa">■</button><span aria-hidden="true">⟳ ▷|</span></div></div><output data-rx-status role="status">Detenido · sin audio</output></div>
          <div class="rx-meters" aria-label="Medidores estáticos de demostración"><div>−∞ &nbsp; −70 &nbsp; −60 &nbsp; −50 &nbsp; −40 &nbsp; −30 &nbsp; −20 &nbsp; −9 &nbsp; −6 &nbsp; −3 &nbsp; 0</div><div>L <i></i> −∞</div><div>R <i></i> −∞</div><small>32-bit float | 44100 Hz · ficticio</small></div>
          <div class="rx-selection-row"><div class="rx-selection-table" aria-label="Lecturas visuales de selección"><span></span><span>Start</span><span>End</span><span>Length</span><span>Low</span><span>High</span><span>Range</span><span>Cursor</span><span>Sel</span><span>00:00:12.000</span><span>00:00:22.000</span><span>00:00:10.000</span><span>0</span><span>22050</span><span>22050</span><span>—</span><span>View</span><span>00:00:00.000</span><span>00:00:40.000</span><span>00:00:40.000</span><span>0</span><span>22050</span><span>22050</span><span>—</span></div><div class="rx-selection-inputs"><label>Selección · inicio (s)<input data-rx-selection="start" type="number" min="0" max="40" step="0.1" value="12"></label><label>Fin (s)<input data-rx-selection="end" type="number" min="0" max="40" step="0.1" value="22"></label><span>h:m:s.ms &nbsp; Hz · sintético</span></div></div>
        </div>
      </div><aside class="rx-sidebar"><div class="rx-browser"><h2>Módulos <small>RX 11 · inventario observado</small></h2><div class="rx-browser-filter">▸ &nbsp; All <span>☰</span></div><div class="rx-chain">☷ &nbsp; Module Chain</div>${Object.entries(rxGroups).map(([group, modules]) => `<details ${group === 'Repair' ? 'open' : ''}><summary>${group} <span>${modules.length}</span></summary><div class="rx-module-list">${modules.map(name => `<button type="button" data-rx-module="${name}" aria-pressed="${name === rxState.module}">${name}</button>`).join('')}</div></details>`).join('')}</div>
        <details class="rx-settings"><summary>Controles del módulo · demostración</summary><div class="rx-controls" data-rx-controls>${rxModuleDetails()}</div><div class="rx-actions"><button type="button" data-rx-render>Renderizar demostración</button></div></details>
        <section class="rx-history"><h2>Historial <small>solo demostración</small></h2><ol data-rx-history><li>Estado inicial sintético</li>${rxState.history.map(name => `<li>${name} · renderizado simulado</li>`).join('')}</ol></section>
      </aside></div>
      <dialog class="rx-dialog" data-rx-dialog aria-labelledby="rx-dialog-title" aria-describedby="rx-dialog-description">
        <header class="rx-dialog-header"><h2 id="rx-dialog-title"></h2><button type="button" data-rx-dialog-close aria-label="Cerrar módulo" autofocus>✕</button></header>
        <p id="rx-dialog-description">Demostración sintética · sin audio ni conexión a iZotope.</p>
        <div class="rx-controls" data-rx-dialog-controls></div>
        <div class="rx-actions"><button type="button" data-rx-render>Renderizar demostración</button></div>
      </dialog>
    </section>`;
  }

  function bindRxWorkbench() {
    const root = $('.rx-workbench');
    rxState.preview = false;
    const status = $('[data-rx-status]', root);
    const dialog = $('[data-rx-dialog]', root);
    let dialogOpener = null;
    dialog.addEventListener('close', () => { dialogOpener?.focus(); dialogOpener = null; });
    dialog.addEventListener('cancel', (event) => { event.preventDefault(); dialog.close(); });
    const updateSelection = () => {
      const start = $('[data-rx-selection="start"]', root);
      const end = $('[data-rx-selection="end"]', root);
      let a = Math.max(0, Math.min(40, Number(start.value) || 0));
      let b = Math.max(a, Math.min(40, Number(end.value) || 0));
      start.value = a; end.value = b;
      const readouts = root.querySelectorAll?.('.rx-selection-table span');
      const clock = seconds => `00:00:${seconds.toFixed(3).padStart(6, '0')}`;
      if (readouts?.length >= 12) { readouts[9].textContent = clock(a); readouts[10].textContent = clock(b); readouts[11].textContent = clock(b - a); }
      const selection = $('.rx-selection', root);
      selection.style.left = `${a / 40 * 100}%`; selection.style.width = `${(b - a) / 40 * 100}%`;
    };
    root.addEventListener('click', (event) => {
      const module = event.target.closest('[data-rx-module]');
      if (module) {
        rxState.module = module.dataset.rxModule;
        $$('[data-rx-module]', root).forEach(button => button.setAttribute('aria-pressed', String(button === module)));
        $('[data-rx-controls]', root).innerHTML = rxModuleDetails();
        $('[data-rx-dialog-controls]', root).innerHTML = rxModuleDetails();
        $('#rx-dialog-title', root).textContent = rxState.module;
        dialogOpener = module;
        if (!dialog.open) dialog.showModal();
      }
      const repairMode = event.target.closest('[data-rx-repair-mode]');
      if (repairMode && ['Attenuate', 'Replace', 'Pattern', 'Partials + Noise'].includes(repairMode.dataset.rxRepairMode)) {
        rxState.repairMode = repairMode.dataset.rxRepairMode;
        $('[data-rx-controls]', root).innerHTML = rxModuleDetails();
        $('[data-rx-dialog-controls]', root).innerHTML = rxModuleDetails();
        $('[data-rx-dialog-controls]', root).querySelector?.(`[data-rx-repair-mode="${rxState.repairMode}"]`)?.focus();
      }
      if (event.target.closest('[data-rx-dialogue-expand]') && rxState.module === 'Dialogue Isolate') {
        rxState.dialogueExpanded = !rxState.dialogueExpanded;
        $('[data-rx-controls]', root).innerHTML = rxModuleDetails();
        $('[data-rx-dialog-controls]', root).innerHTML = rxModuleDetails();
        $('[data-rx-dialog-controls]', root).querySelector?.('[data-rx-dialogue-expand]')?.focus();
      }
      if (event.target.closest('[data-rx-dialog-close]')) dialog.close();
      if (event.target.closest('[data-rx-preview]')) {
        rxState.preview = !rxState.preview;
        $('[data-rx-preview]', root).setAttribute('aria-pressed', String(rxState.preview));
        status.textContent = rxState.preview ? 'Vista previa visual activa · sin audio' : 'Detenido · sin audio';
      }
      if (event.target.closest('[data-rx-stop]')) {
        rxState.preview = false; $('[data-rx-preview]', root).setAttribute('aria-pressed', 'false'); status.textContent = 'Detenido · sin audio';
      }
      if (event.target.closest('[data-rx-render]')) {
        rxState.history.push(rxState.module);
        $('[data-rx-history]', root).innerHTML = `<li>Estado inicial sintético</li>${rxState.history.map(name => `<li>${name} · renderizado simulado</li>`).join('')}`;
        status.textContent = `${rxState.module}: renderizado simulado; no se modificó audio`;
      }
    });
    root.addEventListener('input', (event) => {
      if (event.target.matches('[data-rx-param]')) {
        rxState.values[rxState.module] ??= {};
        // Store numeric text only; do not interpret it as a real RX setting.
        rxState.values[rxState.module][event.target.dataset.rxParam] = event.target.value;
        $$('[data-rx-param]', root).forEach(input => {
          if (input !== event.target && input.dataset.rxParam === event.target.dataset.rxParam) input.value = event.target.value;
        });
      }
      if (event.target.matches('[data-rx-selection]')) updateSelection();
    });
    updateSelection();
  }

  function restorationEditorPage() {
    return editorStep('restoration', 'Restauración', 'Revisa conceptos de reparación y controles de muestras con datos sintéticos.', `
      ${rxWorkbench()}
`);
  }

  function deckGridLines() {
    return warp.gridPositions(clips[1].points, arrangement.offsets[1])
      .map((position, i) => `<i class="deck-beat ${i % 4 === 0 ? 'major' : ''}" style="--x:${position}%"></i>`).join('');
  }

  function deckPhraseSegments() {
    const segments = phraseEditor.segments;
    const tints = { INTRO: 'jade', VERSE2: 'sky', VERSE6: 'lilac', BRIDGE: 'gold', CHORUS: 'green', OUTRO: 'rose' };
    return segments.map((segment, i) => `<button type="button" data-phrase-select="${i}" aria-pressed="${i === phraseEditor.selected}" aria-label="Frase ${i + 1}: ${segment.type ?? 'sin tipo'}" class="phrase ${tints[segment.type] ?? 'phrase-empty'}" style="--x:${segment.start / tracks[0].duration * 100}%;--w:${((segments[i + 1]?.start ?? tracks[0].duration) - segment.start) / tracks[0].duration * 100}%">${segment.type ?? '—'}</button>`).join('');
  }

  function hotCuesGridPage() {
    const item = tracks[0];
    return editorStep('hot-cues-grid', 'Edición de Hot Cues / cuadrícula', 'Revisa los Hot Cues y anclajes de la cuadrícula con el mismo mapa de referencia de tempo y ritmo.', `
      <section class="panel cue-deck" data-panel-id="cue-deck" aria-label="Editor de Hot Cues y cuadrícula">
        ${panel('Preparación de pista', 'Mapa de tempo compartido · sin audio')}
        <div class="deck-timeline">
          <div class="deck-ruler" data-cue-ruler aria-label="Regla de tiempo"><span>0:00</span><span>0:45</span><span>1:30</span><span>2:15</span><span>3:00</span><span>3:48</span></div>
          <div class="grid-wave deck-wave" data-warp-map="shared"><div class="centerline"></div>${waveform({ seed: item.seed, size: 500, mode: 'color' })}<div id="deck-grid-lines" class="deck-grid-lines" aria-hidden="true">${deckGridLines()}</div>
            ${deckCues.filter(c => c.seconds !== null).map(c => `<span data-cue-marker="${c.letter}" class="cue-flag ${c.tint}" style="--x:${c.seconds / item.duration * 100}%"><b>${c.letter}</b></span>`).join('')}
            ${clips[1].points.map((point, i) => `<button type="button" class="anchor-marker" data-grid-anchor="${i}" aria-label="Anclaje de cuadrícula ${zero(i + 1)}" aria-pressed="${i === arrangement.marker}" style="--x:${point + arrangement.offsets[1][i]}%"><b>${zero(i + 1)}</b></button>`).join('')}</div>
        </div>
        <div class="deck-identity"><div class="deck-cover">${sleeve(item.album)}</div><div class="deck-track"><strong>${item.title}</strong><span>${item.artist} · ${item.type}</span></div><div class="deck-stat"><small>BPM</small><b>${item.bpm}.00</b></div><div class="deck-stat"><small>TONALIDAD</small><b>${item.key}</b></div><div class="deck-stat"><small>DURACIÓN</small><b>${time(item.duration)}</b></div></div>
        <div class="deck-summary">
          <div class="deck-overview" data-cue-overview aria-label="Vista general de la pista completa">${waveform({ seed: item.seed, size: 385, mode: 'overview' })}${deckCues.filter(c => c.seconds !== null).map(c => `<i data-cue-marker="${c.letter}" class="overview-cue ${c.tint}" style="--x:${c.seconds / item.duration * 100}%"></i>`).join('')}</div>
          <div class="phrase-lane deck-phrases" data-cue-phrases aria-label="Frases sintéticas">${deckPhraseSegments()}</div>
        </div>
        <div class="deck-tabs" aria-label="Herramientas de edición"><button type="button" class="control" data-deck-mode="cues" aria-pressed="true">CUE EDIT</button><button type="button" class="control" data-deck-mode="grid" aria-pressed="false">GRID EDIT</button><span>Mapa compartido · demostración sin audio</span></div>
        <div class="deck-tools" id="deck-cues"><div class="deck-cue-table"><div class="deck-table-head"><span>HOT CUE</span><span>COMENTARIO</span><span>TIEMPO</span></div>${deckCues.map((cue, i) => `<button type="button" class="deck-cue-row" data-hot-cue="${i}" data-cue-time="${cue.seconds ?? ''}" aria-pressed="${i === selectedDeckCue}"><span class="cue-letter ${cue.tint}">${cue.letter}</span><span>${cue.label}</span><span>${cue.seconds === null ? '—' : time(cue.seconds, true)}</span></button>`).join('')}</div>
          <div class="deck-cue-editor"><label for="deck-comment">Comentario</label><input id="deck-comment" data-cue-comment value="${deckCues[selectedDeckCue].label}" maxlength="40"><span>Color del Hot Cue</span><div class="deck-palette" data-cue-palette>${['pink','violet','lilac','blue','royal','sky','cyan','teal','jade','green','lime','olive','gold','orange','red','rose'].map(color => `<button type="button" class="deck-swatch ${color}" data-cue-color="${color}" aria-label="Color ${color}" aria-pressed="${deckCues[selectedDeckCue].tint === color}"></button>`).join('')}</div><p id="cue-status" role="status">Hot Cue ${deckCues[selectedDeckCue].letter} seleccionado.</p><small>Los tiempos de audio permanecen fijos al editar la cuadrícula.</small></div></div>
        <div class="deck-grid-edit" id="deck-grid-edit" data-grid-edit hidden>
          <div class="grid-edit-section"><span class="grid-edit-heading">GRID EDIT</span>
            <div class="grid-edit-matrix">
              <span class="grid-readout">1.1 Bars</span><button type="button" class="control" data-grid-placeholder disabled title="No disponible">▏</button>
              <button type="button" class="control" data-grid-shift="-3" aria-label="Desplazar cuadrícula -3 ms">◀◀ ▏</button><button type="button" class="control" data-grid-shift="-1" aria-label="Desplazar cuadrícula -1 ms">◀ ▏</button><button type="button" class="control" data-grid-shift="1" aria-label="Desplazar cuadrícula +1 ms">▏ ▶</button><button type="button" class="control" data-grid-shift="3" aria-label="Desplazar cuadrícula +3 ms">▏ ▶▶</button><button type="button" class="control" id="grid-undo" aria-label="Deshacer">↶</button><button type="button" class="control" id="grid-redo" aria-label="Rehacer">↷</button>
              <span class="grid-readout">${item.bpm}.00</span><button type="button" class="control" data-grid-placeholder disabled title="No disponible">BPM</button><button type="button" class="control" data-grid-placeholder disabled title="No disponible">◀◀</button><button type="button" class="control" data-grid-placeholder disabled title="No disponible">◀</button><button type="button" class="control" data-grid-placeholder disabled title="No disponible">▶</button><button type="button" class="control" data-grid-placeholder disabled title="No disponible">▶▶</button><button type="button" class="control grid-lock" id="grid-lock" aria-pressed="${gridEditor.locked}">Bloquear edición</button>
              <span class="grid-readout">TAP</span><button type="button" class="control" data-grid-placeholder disabled title="No disponible">× 2</button><button type="button" class="control" data-grid-placeholder disabled title="No disponible">× ½</button><button type="button" class="control" data-grid-placeholder disabled title="No disponible">▥</button><button type="button" class="control" data-grid-placeholder disabled title="No disponible">▥</button><button type="button" class="control grid-toggle" id="grid-toggle" aria-pressed="true">Cuadrícula rítmica activada</button>
            </div>
          </div>
          <div class="phrase-edit-section"><span class="grid-edit-heading">PHRASE EDIT</span>
            <button type="button" class="control" data-phrase-cut>CUT</button>
            <label for="phrase-type">Tipo de frase</label><select id="phrase-type" data-phrase-type><option value="">Sin tipo</option>${globalThis.CrossMusicDemo.phrases.types.map(type => `<option value="${type}" ${phraseEditor.segments[phraseEditor.selected].type === type ? 'selected' : ''}>${type}</option>`).join('')}</select>
            <button type="button" class="control" data-phrase-clear>CLEAR</button>
            <p data-phrase-status role="status">Demostración: selecciona una frase. CUT divide por la mitad; CLEAR borra su tipo.</p>
          </div>
          <div class="grid-edit-info"><small>ANCLAJE</small><strong id="map-anchor-value">${zero(arrangement.marker + 1)}</strong><small>DESPLAZAMIENTO</small><strong id="map-anchor-offset">${arrangement.offsets[1][arrangement.marker].toFixed(5)} %</strong><span id="map-clip-name">${clips[1].name}</span><p id="grid-edit-status" role="status">Solo cuadrícula sintética · cambios de esta sesión</p><small>Controles atenuados: solo visuales, no operativos.</small></div>
        </div>
        <p class="panel-note">Los anclajes de la cuadrícula usan los mismos desplazamientos que el paso de ajuste de tempo. Los tiempos de los Hot Cues no cambian.</p>
      </section>`);
  }

  function tagsPage() {
    const tags = finalTags[selectedFinalVersion];
    return editorStep('tags', 'Etiquetas', 'Edita los metadatos de la versión final seleccionada y guárdalos en esta demostración local.', `
      <section class="panel tags-panel" data-panel-id="metadata" aria-label="Metadatos de la versión final">
        ${panel(`Etiquetas de la versión final · <span id="tag-title">${selectedFinalVersion === 1 ? 'Candidata A · final' : 'Referencia'}</span>`, 'Versión final seleccionada')}
        <label class="filter-field" for="final-version"><span>Versión</span><select id="final-version"><option value="0" ${selectedFinalVersion === 0 ? 'selected' : ''}>Referencia</option><option value="1" ${selectedFinalVersion === 1 ? 'selected' : ''}>Candidata A · final</option></select></label>
        <div class="tag-fields"><label class="filter-field">Título<input data-tag-field="title" value="${tags.title}" autocomplete="off"></label>
          <label class="filter-field">Artista<input data-tag-field="artist" value="${tags.artist}" autocomplete="off"></label>
          <label class="filter-field">Género<input data-tag-field="genre" value="${tags.genre}" autocomplete="off"></label>
          <label class="filter-field">Tonalidad<input data-tag-field="key" value="${tags.key}" autocomplete="off"></label>
          <label class="filter-field">Tempo (BPM)<input data-tag-field="bpm" inputmode="decimal" value="${tags.bpm}" autocomplete="off"></label></div>
        <div class="panel-actions"><button type="button" class="control primary" data-tag-save>Guardar etiquetas</button></div>
        <p class="panel-note" id="tag-status" role="status" aria-live="polite">Editando los metadatos de ${selectedFinalVersion === 1 ? 'Candidata A · final' : 'Referencia'}.</p>
      </section>
      <section class="panel" data-panel-id="version-context" aria-label="Contexto de la versión">
        ${panel('Contexto de la versión', 'Solo demostración local')}
        <dl class="source-facts"><div><dt>Versión final</dt><dd>${selectedFinalVersion === 1 ? 'Candidata A' : 'Referencia'}</dd></div><div><dt>Pista de origen</dt><dd>${track().title}</dd></div><div><dt>Almacenamiento</dt><dd>Estado de demostración en memoria</dd></div></dl>
        <p class="panel-note">Al guardar, se actualiza esta versión durante la sesión actual de la página. No se escribe ningún archivo ni se contacta con servicios externos.</p>
      </section>`);
  }

  function bindPanelLayout(route) {
    const board = $('[data-editor-board]');
    if (!board) return;
    let state = {};
    try { state = JSON.parse(localStorage.getItem(layoutKey(route)) || '{}'); } catch { state = {}; }
    const panels = [...board.querySelectorAll(':scope > .panel')];
    const panelName = (item) => item.getAttribute('aria-label') || 'panel';
    const actionNames = { select: 'selección', collapse: 'contracción o expansión', 'move-left': 'mover a la izquierda', 'move-right': 'mover a la derecha' };
    const defaults = Object.fromEntries(panels.map((item, index) => [item.dataset.panelId, {
      selected: false,
      collapsed: false,
      span: Number(item.dataset.defaultSpan) || (panels.length === 1 ? 12 : panels.length === 2 ? 6 : panels.length === 3 ? (index < 2 ? 6 : 12) : 4),
    }]));
    const layout = { ...defaults, ...(state.panels || {}) };
    const order = Array.isArray(state.order) ? state.order.filter((id) => defaults[id]).concat(Object.keys(defaults).filter((id) => !state.order.includes(id))) : Object.keys(defaults);
    const persist = () => {
      try { localStorage.setItem(layoutKey(route), JSON.stringify({ panels: layout, order })); } catch { /* Layout persistence is an enhancement. */ }
    };
    const paint = () => {
      for (const item of panels) {
        const id = item.dataset.panelId;
        const name = panelName(item);
        item.dataset.selected = String(Boolean(layout[id].selected));
        item.dataset.collapsed = String(Boolean(layout[id].collapsed));
        item.style.gridColumn = `span ${Math.max(3, Math.min(12, Number(layout[id].span) || 4))}`;
        let tools = item.querySelector('.panel-tools');
        if (!tools) {
          tools = document.createElement('div');
          tools.className = 'panel-tools';
          tools.innerHTML = `<button type="button" class="control icon-button" data-panel-action="select" aria-label="Seleccionar panel ${name}" aria-pressed="false">□</button><button type="button" class="control icon-button" data-panel-action="move-left" aria-label="Mover panel ${name} a la izquierda">←</button><button type="button" class="control icon-button" data-panel-action="move-right" aria-label="Mover panel ${name} a la derecha">→</button><label class="panel-size"><span class="visually-hidden">Ancho del panel ${name}</span><input type="range" min="3" max="12" step="1" value="${layout[id].span}" data-panel-size aria-label="Cambiar el ancho del panel ${name}"></label><button type="button" class="control icon-button" data-panel-action="collapse" aria-label="Contraer panel ${name}" aria-expanded="true">−</button>`;
          item.querySelector('.panel-head')?.append(tools);
        }
        const collapse = item.querySelector('[data-panel-action="collapse"]');
        const select = item.querySelector('[data-panel-action="select"]');
        if (collapse) {
          collapse.setAttribute('aria-expanded', String(!layout[id].collapsed));
          collapse.setAttribute('aria-label', `${layout[id].collapsed ? 'Expandir' : 'Contraer'} ${name}`);
          collapse.textContent = layout[id].collapsed ? '+' : '−';
        }
        if (select) select.setAttribute('aria-pressed', String(layout[id].selected));
        const size = item.querySelector('[data-panel-size]');
        if (size) size.value = layout[id].span;
      }
      for (const id of order) { const item = panels.find((entry) => entry.dataset.panelId === id); if (item) board.append(item); }
    };
    paint();
    $('#reset-layout')?.addEventListener('click', () => {
      try { localStorage.removeItem(layoutKey(route)); } catch { /* Layout reset still works in memory. */ }
      for (const id of Object.keys(defaults)) layout[id] = { ...defaults[id] };
      order.splice(0, order.length, ...Object.keys(defaults));
      paint();
      $('#layout-status').textContent = 'Se restableció la disposición predeterminada de los paneles de este espacio de trabajo.';
    });
    $('#save-layout')?.addEventListener('click', () => {
      persist();
      $('#layout-status').textContent = `Diseño guardado para ${document.querySelector('#breadcrumb-stage').textContent}.`;
    });
    board.addEventListener('click', (event) => {
      const control = event.target.closest('[data-panel-action]');
      if (!control) return;
      const item = control.closest('.panel');
      const id = item?.dataset.panelId;
      if (!id) return;
      if (control.dataset.panelAction === 'select') layout[id].selected = !layout[id].selected;
      if (control.dataset.panelAction === 'collapse') layout[id].collapsed = !layout[id].collapsed;
      if (control.dataset.panelAction === 'move-left' || control.dataset.panelAction === 'move-right') {
        const index = order.indexOf(id);
        const target = index + (control.dataset.panelAction === 'move-left' ? -1 : 1);
        if (target >= 0 && target < order.length) [order[index], order[target]] = [order[target], order[index]];
      }
      paint(); persist();
      $('#layout-status').textContent = `Acción «${actionNames[control.dataset.panelAction]}» aplicada a ${panelName(item)}.`;
    });
    board.addEventListener('input', (event) => {
      if (!event.target.matches('[data-panel-size]')) return;
      const item = event.target.closest('.panel');
      layout[item.dataset.panelId].span = Number(event.target.value);
      paint(); persist();
      $('#layout-status').textContent = `Se actualizó el ancho del panel ${panelName(item)}.`;
    });
    $('#layout-status').textContent = 'Los controles de disposición de los paneles están listos.';
  }

  function bindTags() {
    const selector = $('#final-version');
    selector.addEventListener('change', () => {
      selectedFinalVersion = Number(selector.value);
      for (const field of $$('[data-tag-field]')) field.value = finalTags[selectedFinalVersion][field.dataset.tagField];
      $('#tag-status').textContent = `Editando los metadatos de ${selectedFinalVersion === 1 ? 'Candidata A · final' : 'Referencia'}.`;
      $('#tag-title').textContent = selectedFinalVersion === 1 ? 'Candidata A · final' : 'Referencia';
    });
    $('[data-tag-save]').addEventListener('click', () => {
      const values = Object.fromEntries($$('[data-tag-field]').map((field) => [field.dataset.tagField, field.value.trim()]));
      if (Object.values(values).some((value) => !value)) {
        $('#tag-status').textContent = 'Completa todos los campos de metadatos antes de guardar.';
        return;
      }
      finalTags[selectedFinalVersion] = values;
      $('#tag-status').textContent = `Etiquetas guardadas para ${selectedFinalVersion === 1 ? 'Candidata A · final' : 'Referencia'} durante esta sesión de demostración.`;
    });
  }

  function bindHotCues() {
    const grid = $('[data-warp-map="shared"]');
    const phraseLane = $('[data-cue-phrases]');
    const paintPhrases = () => {
      phraseLane.innerHTML = deckPhraseSegments();
      $('[data-phrase-type]').value = phraseEditor.segments[phraseEditor.selected].type ?? '';
    };
    phraseLane.addEventListener('click', event => {
      const button = event.target.closest('[data-phrase-select]');
      if (!button || !phraseEditor.select(Number(button.dataset.phraseSelect))) return;
      paintPhrases();
      $('[data-phrase-status]').textContent = `Frase ${phraseEditor.selected + 1} seleccionada · demostración sintética.`;
      phraseLane.querySelector(`[data-phrase-select="${phraseEditor.selected}"]`)?.focus();
    });
    $('[data-phrase-cut]').addEventListener('click', () => {
      const changed = phraseEditor.cut();
      paintPhrases();
      $('[data-phrase-status]').textContent = changed ? 'Frase sintética dividida por la mitad; seleccionada la segunda parte.' : 'No se puede dividir esta frase.';
    });
    $('[data-phrase-clear]').addEventListener('click', () => {
      const changed = phraseEditor.clear();
      paintPhrases();
      $('[data-phrase-status]').textContent = changed ? 'Tipo de la frase sintética borrado; límites conservados.' : 'La frase ya está sin tipo.';
    });
    $('[data-phrase-type]').addEventListener('change', event => {
      if (event.target.value) phraseEditor.setType(event.target.value);
      else phraseEditor.clear();
      paintPhrases();
      $('[data-phrase-status]').textContent = `Tipo de frase sintética: ${phraseEditor.segments[phraseEditor.selected].type ?? 'sin tipo'}.`;
    });
    $$('[data-deck-mode]').forEach(button => button.addEventListener('click', () => {
      const isGrid = button.dataset.deckMode === 'grid';
      $('#deck-cues').hidden = isGrid;
      $('#deck-grid-edit').hidden = !isGrid;
      $$('[data-deck-mode]').forEach(item => item.setAttribute('aria-pressed', item === button));
    }));
    $$('[data-hot-cue]').forEach(button => button.addEventListener('click', () => {
      selectedDeckCue = Number(button.dataset.hotCue);
      $$('[data-hot-cue]').forEach(item => item.setAttribute('aria-pressed', item === button));
      $('#deck-comment').value = deckCues[selectedDeckCue].label;
      $$('[data-cue-color]').forEach(item => item.setAttribute('aria-pressed', item.dataset.cueColor === deckCues[selectedDeckCue].tint));
      $('#cue-status').textContent = `Hot Cue ${deckCues[selectedDeckCue].letter} seleccionado.`;
    }));
    $('#deck-comment').addEventListener('input', event => {
      deckCues[selectedDeckCue].label = event.target.value;
      const row = $(`[data-hot-cue="${selectedDeckCue}"]`);
      row.children[1].textContent = event.target.value;
    });
    $$('[data-cue-color]').forEach(button => button.addEventListener('click', () => {
      const cue = deckCues[selectedDeckCue];
      const row = $(`[data-hot-cue="${selectedDeckCue}"]`);
      row.children[0].className = `cue-letter ${button.dataset.cueColor}`;
      $$(`[data-cue-marker="${cue.letter}"]`).forEach(marker => {
        marker.classList.remove(cue.tint);
        marker.classList.add(button.dataset.cueColor);
      });
      cue.tint = button.dataset.cueColor;
      $$('[data-cue-color]').forEach(item => item.setAttribute('aria-pressed', item === button));
    }));
    grid.addEventListener('click', event => {
      const anchor = event.target.closest('[data-grid-anchor]');
      if (!anchor) return;
      arrangement.marker = Number(anchor.dataset.gridAnchor);
      $$('[data-grid-anchor]').forEach(item => item.setAttribute('aria-pressed', item === anchor));
      $('#map-anchor-value').textContent = zero(arrangement.marker + 1);
      $('#map-anchor-offset').textContent = `${arrangement.offsets[1][arrangement.marker].toFixed(5)} %`;
    });
    $('#grid-toggle').addEventListener('click', event => {
      const pressed = event.currentTarget.getAttribute('aria-pressed') === 'true';
      event.currentTarget.setAttribute('aria-pressed', String(!pressed));
      event.currentTarget.textContent = pressed ? 'Cuadrícula rítmica desactivada' : 'Cuadrícula rítmica activada';
      grid.classList.toggle('grid-hidden', pressed);
    });
    function paintGridEdit() {
      clips[1].points.forEach((point, i) => $(`[data-grid-anchor="${i}"]`).style.setProperty('--x', `${point + arrangement.offsets[1][i]}%`));
      $('#deck-grid-lines').innerHTML = deckGridLines();
      $('#map-anchor-offset').textContent = `${arrangement.offsets[1][arrangement.marker].toFixed(5)} %`;
      $$('[data-grid-shift]').forEach(button => { button.disabled = gridEditor.locked; });
      $('#grid-undo').disabled = !gridEditor.canUndo;
      $('#grid-redo').disabled = !gridEditor.canRedo;
      $('#grid-lock').setAttribute('aria-pressed', String(gridEditor.locked));
      $('#grid-lock').textContent = gridEditor.locked ? 'Desbloquear edición' : 'Bloquear edición';
    }
    $$('[data-grid-shift]').forEach(button => button.addEventListener('click', () => {
      const ms = Number(button.dataset.gridShift);
      $('#grid-edit-status').textContent = gridEditor.shift(ms) ? `Cuadrícula desplazada ${ms > 0 ? '+' : ''}${ms} ms.` : 'No se puede desplazar la cuadrícula fuera de la pista.';
      paintGridEdit();
    }));
    $('#grid-undo').addEventListener('click', () => { gridEditor.undo(); $('#grid-edit-status').textContent = 'Cambio de cuadrícula deshecho.'; paintGridEdit(); });
    $('#grid-redo').addEventListener('click', () => { gridEditor.redo(); $('#grid-edit-status').textContent = 'Cambio de cuadrícula rehecho.'; paintGridEdit(); });
    $('#grid-lock').addEventListener('click', () => {
      gridEditor.locked = !gridEditor.locked;
      $('#grid-edit-status').textContent = gridEditor.locked ? 'Edición de cuadrícula bloqueada en esta vista.' : 'Edición de cuadrícula desbloqueada.';
      paintGridEdit();
    });
    paintGridEdit();
  }

  function bindAnalysis() {
    function paint() {
      const version = versions[analysisVersion];
      $('#spectrum').innerHTML = version.bars.map((value) => `<i style="--level:${value}%"></i>`).join('');
      $('#analysis-readings').innerHTML = `<div class="loudness"><dt>Sonoridad integrada</dt><dd>${version.integrated} <small>LUFS</small></dd></div>
        <div><dt>Pico real</dt><dd>${version.peak} <small>dBTP</small></dd></div>
        <div><dt>Rango de sonoridad</dt><dd>${version.range} <small>LU</small></dd></div>
        <div><dt>Factor de cresta</dt><dd>${version.crest} <small>dB</small></dd></div>`;
      $$('[data-version]').forEach((button) => button.setAttribute('aria-pressed', Number(button.dataset.version) === analysisVersion));
    }
    $$('[data-version]').forEach((button) => button.addEventListener('click', () => { analysisVersion = Number(button.dataset.version); paint(); }));
    paint();
  }

  const routes = {
    'source-check': [sourceCheckPage, bindSourceCheck],
    restoration: [restorationEditorPage, bindRxWorkbench],
    warp: [warpEditorPage, bindWarp],
    'hot-cues-grid': [hotCuesGridPage, bindHotCues],
    tags: [tagsPage, bindTags],
    library: [libraryPage, bindLibrary],
    'dj-preparation': [djPage, bindDj],
    'restoration-legacy': [restorationPage, bindRestoration],
    'warp-legacy': [warpPage, bindWarp],
    'sample-repair': [samplePage, bindSample],
    analysis: [analysisPage, bindAnalysis],
  };
  let cleanUp = null;
  let sourceCheckReact = null;

  function navigate(moveFocus = false) {
    const hash = location.hash.slice(1);
    if (active && (hash === 'workspace' || hash === 'listening-desk')) return;
    const route = Object.hasOwn(routes, hash) ? hash : 'source-check';
    if (route === active) return;
    if (active === 'dj-preparation') stop();
    cleanUp?.();
    active = route;
    if (route === 'source-check') renderSourceInspector();
    else inspectorContent.innerHTML = defaultInspectorMarkup;
    for (const link of nav) {
      if (link.hash === `#${route}`) {
        link.setAttribute('aria-current', 'page');
        footer.textContent = link.textContent.trim();
      } else link.removeAttribute('aria-current');
    }
    for (const link of treeLinks) {
      if (link.hash === `#${route}`) link.setAttribute('aria-current', 'page');
      else link.removeAttribute('aria-current');
    }
    const title = nav.find((link) => link.hash === `#${route}`)?.textContent.trim() ?? 'Comprobación de origen';
    document.querySelector('#breadcrumb-stage').textContent = title;
    document.querySelector('#inspector-step').textContent = title;
    document.querySelector('#inspector-description').textContent = {
      'source-check': 'Verificación del origen en modo de solo lectura',
      restoration: 'Módulos de reparación sintéticos',
      warp: 'Tempo del clip y mapa compartido',
      'hot-cues-grid': 'Hot Cues y alineación de la cuadrícula rítmica',
      tags: 'Metadatos de la versión final',
    }[route] ?? 'Espacio de trabajo local del editor';
    const showLibrary = route === 'library';
    desk.setAttribute('data-layout', showLibrary ? 'expanded' : 'compact');
    $('#queue-details', desk).open = showLibrary;
    $('#open-deck', desk).hidden = route === 'dj-preparation';
    const [view, bind] = routes[route];
    main.innerHTML = view();
    cleanUp = bind();
    if (route === 'source-check') {
      const unbind = cleanUp;
      sourceCheckReact = window.CrossMusicSourceCheck.mount(
        $('[data-source-check-react-root]'), sourceCheckState(),
      );
      cleanUp = () => {
        unbind?.();
        sourceCheckReact?.unmount();
        sourceCheckReact = null;
      };
      updateSourceCheckDetails(selectedSourceTrack());
    }
    if (['source-check', 'restoration', 'warp', 'hot-cues-grid', 'tags'].includes(route)) bindPanelLayout(route);
    if (moveFocus) {
      $('h1').focus({ preventScroll: true });
      window.scrollTo(0, 0);
    }
  }

  renderListeningDesk();
  desk.hidden = false;
  bindLibraryFolders();
  document.querySelectorAll('[data-activity-action]').forEach((button) => button.addEventListener('click', () => {
    const action = button.dataset.activityAction;
    if (action === 'sidebar') {
      const collapsed = shell.dataset.sidebarCollapsed === 'true';
      shell.dataset.sidebarCollapsed = String(!collapsed);
      button.setAttribute('aria-pressed', String(collapsed));
      button.classList.toggle('is-active', collapsed);
      button.setAttribute('aria-label', collapsed ? 'Explorador' : 'Mostrar explorador');
      const collapseButton = document.querySelector('[data-sidebar-collapse]');
      collapseButton.setAttribute('aria-expanded', String(collapsed));
      collapseButton.setAttribute('aria-label', collapsed ? 'Contraer explorador' : 'Expandir explorador');
    }
    if (action === 'inspector') {
      const visible = shell.dataset.inspectorVisible === 'true';
      shell.dataset.inspectorVisible = String(!visible);
      button.setAttribute('aria-pressed', String(!visible));
      button.classList.toggle('is-active', !visible);
      document.querySelector('[data-inspector-hide]').setAttribute('aria-pressed', String(!visible));
    }
    if (action === 'layout') {
      button.setAttribute('aria-pressed', 'true');
      button.classList.add('is-active');
      const layoutStatus = document.querySelector('#layout-status');
      if (layoutStatus) {
        layoutStatus.focus();
        layoutStatus.textContent = 'Los controles de disposición del espacio de trabajo están listos.';
      }
    }
  }));
  document.querySelector('[data-sidebar-collapse]').addEventListener('click', (event) => {
    const expanded = event.currentTarget.getAttribute('aria-expanded') === 'true';
    shell.dataset.sidebarCollapsed = String(expanded);
    event.currentTarget.setAttribute('aria-expanded', String(!expanded));
    event.currentTarget.setAttribute('aria-label', expanded ? 'Expandir explorador' : 'Contraer explorador');
    const button = document.querySelector('[data-activity-action="sidebar"]');
    button.setAttribute('aria-pressed', String(!expanded));
    button.classList.toggle('is-active', !expanded);
  });
  document.querySelector('[data-inspector-hide]').addEventListener('click', (event) => {
    const visible = event.currentTarget.getAttribute('aria-pressed') === 'true';
    shell.dataset.inspectorVisible = String(!visible);
    event.currentTarget.setAttribute('aria-pressed', String(!visible));
    event.currentTarget.setAttribute('aria-label', visible ? 'Mostrar inspector' : 'Ocultar inspector');
    const button = document.querySelector('[data-activity-action="inspector"]');
    button.setAttribute('aria-pressed', String(!visible));
    button.classList.toggle('is-active', !visible);
  });
  document.querySelector('[data-inspector-collapse]').addEventListener('click', (event) => {
    const expanded = event.currentTarget.getAttribute('aria-expanded') === 'true';
    shell.dataset.inspectorCollapsed = String(expanded);
    event.currentTarget.setAttribute('aria-expanded', String(!expanded));
    event.currentTarget.textContent = expanded ? '+' : '−';
    event.currentTarget.setAttribute('aria-label', expanded ? 'Expandir inspector' : 'Contraer inspector');
  });
  document.querySelectorAll('.inspector-heading [data-inspector-dock]').forEach((button) => button.addEventListener('click', () => {
    shell.dataset.inspectorSide = button.dataset.inspectorDock;
    document.querySelector('#inspector-description').textContent = `Panel acoplado a la ${button.dataset.inspectorDock === 'left' ? 'izquierda' : 'derecha'}`;
  }));
  document.querySelector('#inspector-size').addEventListener('input', (event) => {
    shell.style.setProperty('--inspector-size', `${event.currentTarget.value}px`);
    document.querySelector('#inspector-size-value').textContent = `${event.currentTarget.value} px`;
  });
  window.addEventListener('hashchange', () => navigate(true));
  navigate();
})();
