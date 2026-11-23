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
  const fakinInitialColumnWidths = [190, 210, 250, 175, 250, 110, 110, 105, 100, 110, 95, 100, 110, 280];
  const fakinColumnWidths = [...fakinInitialColumnWidths];
  let fakinResizeDrag = null;
  const fakinColumns = [
    'Artista', 'Título', 'Nombre del archivo', 'Álbum', 'Ruta', 'Samplerate',
    'Bits por sample', 'Duración', 'Tamaño', 'Fecha', 'Silencio', 'Clipping',
    'Máx. clipping', 'Comentarios',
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
    { name: 'Reference', integrated: '−12.8', peak: '−1.4', range: '5.2', crest: '12.0', bars: [13, 23, 34, 39, 42, 57, 62, 70, 59, 52, 47, 35, 30, 29, 25, 17, 12, 9] },
    { name: 'Candidate A', integrated: '−10.2', peak: '−0.8', range: '4.6', crest: '10.6', bars: [16, 28, 40, 45, 50, 62, 73, 78, 69, 60, 54, 42, 33, 28, 25, 20, 15, 10] },
  ];

  const dj = { time: 67.5, zoom: 1, view: { start: 0, end: 228 }, cue: -1, loop: null, grid: true, running: false, frame: null };
  const library = { query: '', genre: '', playlist: playlists[0], album: '' };
  let queueSource = playlists[0];
  const restore = { issue: 0, preview: false, reviewed: new Set() };
  const arrangement = { clip: 1, marker: 1, offsets: clips.map(({ points }) => points.map(() => 0)) };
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
      item.artist, item.title, `${item.title}.wav`, album.name, `/${folder.path}/${item.title}.wav`,
      '44.100 Hz', '24', `${minutes}:${seconds}`, `${Math.round(item.duration * 0.42)} MB`,
      '23/10/2025', 'No detectado', file.condition === 'Poor' ? 'Revisar' : 'No detectado',
      file.condition === 'Poor' ? '−0,3 dBFS' : '—', file.evidence,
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
      return `<tr data-fakin-file="${file.id}" aria-selected="${selected}" tabindex="0">${fakinMetadata(file).map((value) => `<td>${value}</td>`).join('')}</tr>`;
    }).join('') || '<tr><td class="fakin-empty" colspan="14">No hay archivos sintéticos que coincidan con estos filtros.</td></tr>';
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
      const button = document.querySelector(`[data-source-mode="${mode}"]`);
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
        <p class="source-preview-disclaimer">Solo es una maqueta visual · no se reproduce audio</p>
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
      queueButton.textContent = library.playlist === queueSource ? `${name} is queued` : `Queue ${name.toLowerCase()}`;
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
    return `${page('restoration', 'Restoration', 'Inspect marked events and compare two synthetic views of a vinyl transfer.', {
      label: 'Review source', name: 'Vinyl Transfer', detail: 'Demo take · 40-second excerpt',
      specs: [['Marked events', zero(issues.length)]],
    })}
      <div class="restoration-console">
        <section class="panel" aria-label="Restoration preview">
          ${panel('Vinyl transfer · Demo take', '40 s excerpt')}
          <div class="sub-toolbar" role="group" aria-label="Transfer view">
            <button class="control" data-preview="false">Source view</button><button class="control" data-preview="true">Treatment preview</button>
          </div>
          <div class="restore-stage" id="restore-stage"></div>
        </section>
        <div class="review-console">
          <section class="panel" aria-label="Issue map">
            ${panel('Issue map', '03 events')}
            <div class="cue-list">${issues.map((issue, i) => `<button class="cue-row" data-issue="${i}">
              <span class="cue-letter gold">${zero(i + 1)}</span>
              <span class="cue-name">${issue.name}<small>${issue.kind}</small></span>
              <span class="cue-time">${time(issue.time, true)}</span></button>`).join('')}</div>
            <div class="panel-actions"><button id="review-issue" class="control"></button></div>
            <p class="panel-note" id="review-count" role="status"></p>
          </section>
          <section class="panel issue-detail" aria-label="Selected event">
            ${panel('Selected event')}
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
      $('#issue-context').innerHTML = `<p class="event-readout">${restore.preview ? 'Illustrative treatment' : 'Synthetic source'} <span>·</span> ${time(issue.time, true)}</p>
        <h3>${issue.name}</h3><p>${issue.description}</p>
        <p class="context-note">The two traces are fixtures. This demo does not repair audio.</p>`;
      $$('[data-preview]').forEach((button) => button.setAttribute('aria-pressed', String(restore.preview) === button.dataset.preview));
      $$('[data-issue]').forEach((button) => button.setAttribute('aria-pressed', Number(button.dataset.issue) === restore.issue));
      $('#review-issue').textContent = restore.reviewed.has(restore.issue) ? 'Mark as unreviewed' : 'Mark as reviewed';
      $('#review-count').textContent = `${restore.reviewed.size} of ${issues.length} events reviewed`;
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
    return `${page('warp', 'Warp', 'Select a clip in the arrangement, then inspect and nudge its beat anchors.', {
      label: 'Demo session', name: 'Night Transit Arrangement', detail: `${clips.length} clip lanes`,
      specs: [['Tempo', '128 BPM'], ['Meter', '4 / 4']],
    })}
      <div class="warp-console">
        <section class="panel arrangement" aria-label="Arrangement">
          ${panel('Arrangement', '128 BPM · 4 / 4')}
          <div class="arrangement-axis"><span></span><div><span>1.1</span><span>5.1</span><span>9.1</span><span>13.1</span><span>17.1</span></div></div>
          ${clips.map((clip, i) => `<div class="arrangement-row">
            <span class="lane-label"><small>${zero(i + 1)}</small>${i === 0 ? 'Reference' : i === 1 ? 'Deck A' : 'Layer'}</span>
            <div class="clip-lane"><button class="clip-button ${clip.color}" data-clip="${i}" style="--x:${clip.left}%;--w:${clip.width}%">
              <span>${clip.name}</span>${waveform({ seed: 6 + i * 3, mode: 'neutral', size: 160 })}</button></div>
          </div>`).join('')}
        </section>
        <div class="work-grid warp-detail">
          <section class="panel" aria-label="Clip Detail">
            ${panel('Clip Detail', '<span id="clip-name"></span>')}
            <div class="clip-detail">
              <div class="even-axis" aria-hidden="true"><span>1.1</span><span>3.1</span><span>5.1</span><span>7.1</span><span>9.1</span></div>
              <div class="warp-wave" id="warp-wave"></div>
            </div>
            <p class="panel-note">Numbered anchors remain ordered. Nudge the selected anchor in the inspector.</p>
          </section>
          <section class="panel" aria-label="Warp anchor inspector">
            ${panel('Warp anchors', 'Offset in demo ticks')}
            <div class="inside"><label class="filter-field" for="warp-anchor"><span>Anchor</span><select id="warp-anchor">
              ${[1, 2, 3, 4].map((i) => `<option value="${i - 1}">Anchor ${zero(i)}</option>`).join('')}</select></label>
              <dl class="data-lines"><div><dt>Offset</dt><dd><output id="warp-offset" for="warp-anchor"></output></dd></div></dl>
              <div class="inline-controls"><button id="nudge-back" class="control">−1 tick</button><button id="nudge-forward" class="control">+1 tick</button></div>
              <button id="reset-warp" class="control reset-warp">Reset anchor</button>
            </div>
          </section>
        </div>
      </div>`;
  }

  function warpEditorPage() {
    return editorStep('warp', 'Warp', 'Align clip timing with an Ableton-inspired arrangement and editable beat anchors.', `
      <section class="panel arrangement" data-panel-id="arrangement" aria-label="Ableton-style clip view">
        ${panel('Arrangement · Clip View', '128 BPM · 4 / 4')}
        <div class="arrangement-axis"><span></span><div><span>1.1</span><span>5.1</span><span>9.1</span><span>13.1</span><span>17.1</span></div></div>
        ${clips.map((clip, i) => `<div class="arrangement-row"><span class="lane-label"><small>${zero(i + 1)}</small>${i === 0 ? 'Reference' : i === 1 ? 'Deck A' : 'Layer'}</span><div class="clip-lane"><button class="clip-button ${clip.color}" data-clip="${i}" aria-pressed="${i === arrangement.clip}" style="--x:${clip.left}%;--w:${clip.width}%"><span>${clip.name}</span>${waveform({ seed: 6 + i * 3, mode: 'neutral', size: 160 })}</button></div></div>`).join('')}
      </section>
      <section class="panel" data-panel-id="warp-map" aria-label="Clip Detail and warp map">
        ${panel('Clip Detail', '<span id="clip-name"></span> · shared map')}
        <div class="clip-detail"><div class="even-axis" aria-hidden="true"><span>1.1</span><span>3.1</span><span>5.1</span><span>7.1</span><span>9.1</span></div><div class="warp-wave" id="warp-wave" data-warp-map="shared"></div></div>
        <div class="inside warp-inspector"><label class="filter-field" for="warp-anchor"><span>Anchor</span><select id="warp-anchor">${[1, 2, 3, 4].map((i) => `<option value="${i - 1}">Anchor ${zero(i)}</option>`).join('')}</select></label>
          <dl class="data-lines"><div><dt>Offset</dt><dd><output id="warp-offset" for="warp-anchor"></output></dd></div></dl>
          <div class="inline-controls"><button id="nudge-back" class="control">−1 tick</button><button id="nudge-forward" class="control">+1 tick</button><button id="reset-warp" class="control">Reset anchor</button></div></div>
        <p class="panel-note">Hot Cues / Grid Edit reads the same authoritative warp/grid map.</p>
      </section>`);
  }

  function bindWarp() {
    const selector = $('#warp-anchor');
    function paint() {
      const clip = clips[arrangement.clip];
      const offsets = arrangement.offsets[arrangement.clip];
      $('#clip-name').textContent = clip.name;
      selector.value = arrangement.marker;
      $('#warp-offset').value = signed(offsets[arrangement.marker]) + ' ticks';
      $('#reset-warp').setAttribute('aria-disabled', offsets[arrangement.marker] === 0);
      $$('[data-clip]').forEach((button) => button.setAttribute('aria-pressed', Number(button.dataset.clip) === arrangement.clip));
      $('#warp-wave').innerHTML = `<div class="centerline"></div>
        ${waveform({ size: 410, seed: 6 + arrangement.clip * 3, mode: 'neutral' })}
        ${clip.points.map((point, i) => `<button class="anchor-marker" data-anchor="${i}" aria-label="Anchor ${zero(i + 1)}" aria-pressed="${i === arrangement.marker}" style="--x:${point + offsets[i]}%"><b>${zero(i + 1)}</b></button>`).join('')}`;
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
    return `${page('sample-repair', 'Sample Repair', 'Redraw individual points in a short synthetic waveform excerpt.', {
      label: 'Pencil source', name: 'Synthetic Impulse', detail: 'Normalized amplitude',
      specs: [['Samples', sample.editor.values.length]],
    })}
      <div class="sample-console">
        <section class="panel" aria-label="Sample waveform">
          ${panel('Sample waveform', '17 samples · extreme zoom')}
          <div class="sample-stage"><div class="sample-axis" aria-hidden="true"><span>+100</span><span>0</span><span>−100</span></div>
            <div id="sample-plot" aria-hidden="true"><svg id="sample-svg" viewBox="0 0 1000 300" preserveAspectRatio="none"></svg></div>
          </div>
          <div class="sample-ruler" aria-hidden="true"><span>000</span><span>004</span><span>008</span><span>012</span><span>016</span></div>
          <p class="panel-note">Draw on the waveform, or select a sample and adjust its amplitude with the arrow keys.</p>
        </section>
        <section class="panel sample-controls-panel" aria-label="Sample controls">
          <header class="panel-head"><h2>Sample controls</h2><span class="mode-label">${icon('sample-repair')} Pencil</span></header>
          <div class="sample-dock">
            <label class="filter-field" for="sample-index"><span>Sample index</span><select id="sample-index">
              ${sample.editor.values.map((_, i) => `<option value="${i}">${zero(i, 3)}</option>`).join('')}</select></label>
            <div class="sample-amplitude">
              <label for="sample-value">Amplitude</label>
              <div class="sample-value-line"><input type="range" id="sample-value" min="-100" max="100" step="1"><output id="sample-readout" for="sample-value"></output></div>
            </div>
            <div class="inline-controls"><button id="undo-sample" class="control" aria-disabled="true">Undo edit</button><button id="reset-sample" class="control" aria-disabled="true">Reset samples</button></div>
          </div>
          <p class="panel-note" id="sample-status" role="status">Original fixture loaded.</p>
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
      status.textContent = `Pencil stroke ended at sample ${zero(sample.index, 3)}.`;
    });
    function cancelStroke(event) {
      if (pointer !== event.pointerId) return;
      pointer = null;
      editor.cancel();
      paint();
      status.textContent = 'Pencil stroke canceled.';
    }
    plot.addEventListener('pointercancel', cancelStroke);
    plot.addEventListener('lostpointercapture', cancelStroke);
    selector.addEventListener('change', () => { sample.index = Number(selector.value); paint(); });
    slider.addEventListener('input', () => {
      editor.set(sample.index, Number(slider.value));
      paint();
    });
    slider.addEventListener('change', () => {
      status.textContent = `Sample ${zero(sample.index, 3)} set to ${signed(editor.values[sample.index])}.`;
    });
    $('#undo-sample').addEventListener('click', () => {
      if (pointer === null && editor.undo()) {
        paint();
        status.textContent = 'Last sample edit undone.';
      }
    });
    $('#reset-sample').addEventListener('click', () => {
      if (pointer !== null || !editor.changed) return;
      editor.reset();
      paint();
      status.textContent = 'Original sample values restored.';
    });
    paint();
    return () => { if (pointer !== null) editor.cancel(); };
  }

  function analysisPage() {
    return `${page('analysis', 'Analysis', 'Compare fixed loudness readings and a spectrum profile across two demo versions.', {
      label: 'Analysis fixture', name: 'Master Comparison', detail: 'Fixed loudness and spectrum data',
      specs: [['Versions', zero(versions.length)]],
    })}
      <div class="analysis-console">
        <section class="panel" aria-label="Version readings">
          ${panel('Version readings', 'Fixture values')}
          <div class="sub-toolbar" role="group" aria-label="Version">
            ${versions.map((version, i) => `<button class="control" data-version="${i}">${version.name}</button>`).join('')}
          </div>
          <dl class="meter-strip" id="analysis-readings"></dl>
        </section>
        <section class="panel" aria-label="Spectrum profile">
          ${panel('Spectrum profile', 'Static fixture')}
          <div class="spectrum-stage">
            <div class="spectrum-scale" aria-hidden="true"><span>0 dB</span><span>−20</span><span>−40</span><span>−60</span></div>
            <div class="spectrum" id="spectrum" aria-hidden="true"></div>
            <div class="spectrum-axis" aria-hidden="true"><span>25 Hz</span><span>100</span><span>500</span><span>2 kHz</span><span>10 kHz</span></div>
          </div>
          <p class="panel-note">The profile illustrates the layout. It is not generated from sound.</p>
        </section>
      </div>`;
  }

  function editorStep(route, title, description, panels) {
    return `<div class="editor-step" data-editor-step="${route}">${page(route, title, description, {
      label: 'Origen seleccionado', name: track().title, detail: `${track().artist} · ${track().type}`,
      specs: [['Tempo', `${track().bpm} BPM`], ['Key', track().key]],
    })}
      <div class="layout-toolbar">
        <strong>Diseño</strong>
        <span id="layout-status" role="status" aria-live="polite" tabindex="-1"></span>
        <button type="button" id="save-layout" class="control">Guardar diseño</button>
        <button type="button" id="reset-layout" class="control">Restablecer diseño</button>
      </div>
      <div class="editor-board" data-editor-board>${panels}</div></div>`;
  }

  function sourceCheckPage() {
    return `<div class="editor-step source-check-step">
      <div class="source-library-stage">
      <section class="panel source-file-table-panel" aria-labelledby="source-file-table-title">
        <header class="source-table-heading"><div><p class="eyebrow">SOURCE CHECK · DEMO SINTÉTICA</p><h2 id="source-file-table-title">Archivos de la carpeta seleccionada</h2></div><span id="source-file-count" class="source-file-count" role="status" aria-live="polite"></span></header>
        <label class="source-file-search-label" for="source-file-search">Buscar artista, título o nombre de archivo</label>
        <input id="source-file-search" type="search" autocomplete="off" placeholder="Buscar en esta carpeta">
        <div class="source-table-wrap"><table id="source-file-table" aria-label="Archivos sintéticos de Música"><thead><tr><th scope="col">Artista</th><th scope="col">Título</th><th scope="col">Nombre de archivo</th><th scope="col">Comprobación de origen</th></tr></thead><tbody id="source-file-table-body"></tbody></table></div>
      </section>
      <section id="source-preview-panel" class="panel source-preview-panel" aria-label="Previsualización del archivo seleccionado"></section>
      </div>
      <div class="spek-toolbar" aria-label="Barra de herramientas de Source Check">
        <div class="spek-toolbar-actions"><button type="button" class="spek-toolbar-action" aria-label="Abrir archivo">Abrir</button><button type="button" class="spek-toolbar-action" aria-label="Guardar análisis">Guardar</button><button type="button" class="spek-toolbar-action" aria-label="Ayuda">Ayuda</button></div>
        <span class="spek-toolbar-title">Spek</span>
        <div class="spek-toolbar-mode-switch" role="group" aria-label="Modo de comprobación de origen">
          <button type="button" data-source-mode="spek" aria-pressed="true">Spek</button>
          <button type="button" data-source-mode="fakin" aria-pressed="false">Fakin' The Funk</button>
        </div>
      </div>
      <section id="fakin-library-view" class="fakin-library-view" aria-label="Biblioteca sintética de Fakin' The Funk" hidden>
        <header class="fakin-library-header"><div><p class="fakin-eyebrow">FAKIN' THE FUNK · DEMOSTRACIÓN SINTÉTICA</p><h2>Biblioteca</h2></div><label for="fakin-file-search">Buscar</label><input id="fakin-file-search" type="search" autocomplete="off" placeholder="Artista, título o archivo"><label for="fakin-quality-filter">Estado · Calidad</label><select id="fakin-quality-filter"><option value="all">Todos los estados</option><option value="Healthy">Correcto</option><option value="Review">Revisar</option><option value="Poor">Deficiente</option></select></header>
        <div class="fakin-library-workspace">
          <nav class="fakin-folder-tree" aria-label="Carpetas de música"><h3>Carpetas</h3><p>Ruta actual: <strong id="fakin-folder-current">Música</strong></p>${sourceFolders.map((folder) => `<button type="button" data-fakin-folder="${folder.id}" aria-current="${folder.id === sourceFolderId ? 'location' : 'false'}">${folder.name}</button>`).join('')}</nav>
          <div class="fakin-table-wrap"><table class="fakin-file-table"><colgroup>${fakinColumns.map(() => '<col>').join('')}</colgroup><thead><tr>${fakinColumns.map((label, index) => `<th scope="col"><span>${label}</span><button type="button" role="separator" aria-orientation="vertical" class="fakin-column-resizer" data-fakin-resize="${index}" aria-label="Cambiar ancho de ${label}" aria-valuemin="72" aria-valuemax="520" aria-valuenow="${fakinColumnWidths[index]}" title="Cambiar ancho de ${label}"></button>`).join('')}</tr></thead><tbody id="fakin-file-table-body"></tbody></table></div>
        </div>
      </section>
      <div data-source-check-react-root></div>
    </div>`;
  }

  function restorationEditorPage() {
    return editorStep('restoration', 'Restoration', 'Review repair concepts and sample-level affordances using synthetic fixtures only.', `
      <section class="panel" data-panel-id="repair-map" aria-label="RX-style restoration modules">
        ${panel('Restoration modules', 'RX-style repair overview')}
        <div id="restore-stage" class="restore-stage"><div class="restore-plot" aria-hidden="true"><div class="centerline"></div>${waveform({ seed: 49, size: 220, mode: 'neutral' })}</div></div>
        <div class="module-list"><button class="module-choice" aria-pressed="true"><span>01</span><strong>De-click</strong><small>Transient review</small></button>
          <button class="module-choice" aria-pressed="false"><span>02</span><strong>De-hum</strong><small>Tonal review</small></button>
          <button class="module-choice" aria-pressed="false"><span>03</span><strong>De-noise</strong><small>Noise-floor review</small></button></div>
        <p class="panel-note">Illustrative modules only. This prototype does not repair or render audio.</p>
      </section>
      <section class="panel" data-panel-id="sample-pencil" aria-label="Audacity-style sample pencil">
        ${panel('Sample pencil', 'Audacity-style affordance')}
        <div class="sample-stage"><div class="sample-axis" aria-hidden="true"><span>+100</span><span>0</span><span>−100</span></div><div id="sample-plot" aria-hidden="true"><svg id="sample-svg" viewBox="0 0 1000 300"><polyline class="sample-line" points="20,170 80,130 140,105 200,100 260,115 320,140 380,180 440,205 500,35 560,210 620,195 680,150 740,120 800,105 860,110 920,135 980,160"/></svg></div></div>
        <p class="panel-note">A close-up drawing affordance is shown for orientation. No sample data is changed here.</p>
      </section>
      <section class="panel" data-panel-id="event-notes" aria-label="Restoration event notes">
        ${panel('Event notes', 'Synthetic source markers')}
        <div class="cue-list">${issues.map((issue, i) => `<div class="cue-row"><span class="cue-letter gold">${zero(i + 1)}</span><span class="cue-name">${issue.name}<small>${issue.kind}</small></span><span class="cue-time">${time(issue.time, true)}</span></div>`).join('')}</div>
      </section>`);
  }

  function hotCuesGridPage() {
    return editorStep('hot-cues-grid', 'Hot Cues / Grid Edit', 'Review cue locations and grid anchors against the same authoritative warp/grid map.', `
      <section class="panel cue-editor" data-panel-id="hot-cues" aria-label="Hot cues">
        ${panel('Hot cues', 'Five synthetic markers')}
        <div class="cue-list">${cues.map((cue, i) => `<button type="button" class="cue-row" data-hot-cue="${i}" aria-pressed="${i === 0}"><span class="cue-letter ${cue.tint}">${cue.letter}</span><span class="cue-name">${cue.label}<small>Bar ${i * 4 + 1}</small></span><span class="cue-time">${time(cue.fraction * track().duration, true)}</span></button>`).join('')}</div>
        <p class="panel-note" id="cue-status" role="status">Cue A selected.</p>
      </section>
      <section class="panel grid-editor" data-panel-id="beat-grid" aria-label="Beat grid editor">
        ${panel('Beat grid', 'Shared warp map')}
        <div class="grid-wave" data-warp-map="shared"><div class="grid-lines" aria-hidden="true"></div>${waveform({ seed: track().seed, size: 360, mode: 'neutral' })}
          ${clips[1].points.map((point, i) => `<button type="button" class="anchor-marker" data-grid-anchor="${i}" aria-label="Grid anchor ${zero(i + 1)}" aria-pressed="${i === arrangement.marker}" style="--x:${point + arrangement.offsets[1][i]}%"><b>${zero(i + 1)}</b></button>`).join('')}</div>
        <div class="inline-controls"><button type="button" class="control" id="grid-toggle" aria-pressed="true">Beat grid on</button><button type="button" class="control" id="grid-nudge">Nudge selected +1 tick</button></div>
        <p class="panel-note">Grid anchors use the same warp offsets as the Warp step.</p>
      </section>
      <section class="panel" data-panel-id="map-status" aria-label="Warp map status">
        ${panel('Map status', 'Authoritative mapping')}
        <dl class="source-facts compact"><div><dt>Map identity</dt><dd>Shared demo map</dd></div><div><dt>Selected clip</dt><dd id="map-clip-name">${clips[1].name}</dd></div><div><dt>Selected anchor</dt><dd id="map-anchor-value">${zero(arrangement.marker + 1)}</dd></div><div><dt>Offset</dt><dd id="map-anchor-offset">${signed(arrangement.offsets[1][arrangement.marker])} ticks</dd></div></dl>
      </section>`);
  }

  function tagsPage() {
    const tags = finalTags[selectedFinalVersion];
    return editorStep('tags', 'Tags', 'Edit metadata for the selected final version and save it to this local demo state.', `
      <section class="panel tags-panel" data-panel-id="metadata" aria-label="Final version metadata">
        ${panel(`Final version tags · <span id="tag-title">${selectedFinalVersion === 1 ? 'Candidate A · final' : 'Reference'}</span>`, 'Selected final version')}
        <label class="filter-field" for="final-version"><span>Version</span><select id="final-version"><option value="0" ${selectedFinalVersion === 0 ? 'selected' : ''}>Reference</option><option value="1" ${selectedFinalVersion === 1 ? 'selected' : ''}>Candidate A · final</option></select></label>
        <div class="tag-fields"><label class="filter-field">Title<input data-tag-field="title" value="${tags.title}" autocomplete="off"></label>
          <label class="filter-field">Artist<input data-tag-field="artist" value="${tags.artist}" autocomplete="off"></label>
          <label class="filter-field">Genre<input data-tag-field="genre" value="${tags.genre}" autocomplete="off"></label>
          <label class="filter-field">Key<input data-tag-field="key" value="${tags.key}" autocomplete="off"></label>
          <label class="filter-field">Tempo (BPM)<input data-tag-field="bpm" inputmode="decimal" value="${tags.bpm}" autocomplete="off"></label></div>
        <div class="panel-actions"><button type="button" class="control primary" data-tag-save>Guardar etiquetas</button></div>
        <p class="panel-note" id="tag-status" role="status" aria-live="polite">Editing ${selectedFinalVersion === 1 ? 'Candidate A · final' : 'Reference'} metadata.</p>
      </section>
      <section class="panel" data-panel-id="version-context" aria-label="Version context">
        ${panel('Version context', 'Local demo only')}
        <dl class="source-facts"><div><dt>Final version</dt><dd>${selectedFinalVersion === 1 ? 'Candidate A' : 'Reference'}</dd></div><div><dt>Source track</dt><dd>${track().title}</dd></div><div><dt>Storage</dt><dd>In-memory demo state</dd></div></dl>
        <p class="panel-note">Saving updates this selected version in the current page session. No file or external service is written.</p>
      </section>`);
  }

  function bindPanelLayout(route) {
    const board = $('[data-editor-board]');
    if (!board) return;
    let state = {};
    try { state = JSON.parse(localStorage.getItem(layoutKey(route)) || '{}'); } catch { state = {}; }
    const panels = [...board.querySelectorAll(':scope > .panel')];
    const defaults = Object.fromEntries(panels.map((item, index) => [item.dataset.panelId, {
      selected: false,
      collapsed: false,
      span: panels.length === 2 ? 6 : panels.length === 3 ? (index < 2 ? 6 : 12) : 4,
    }]));
    const layout = { ...defaults, ...(state.panels || {}) };
    const order = Array.isArray(state.order) ? state.order.filter((id) => defaults[id]).concat(Object.keys(defaults).filter((id) => !state.order.includes(id))) : Object.keys(defaults);
    const persist = () => {
      try { localStorage.setItem(layoutKey(route), JSON.stringify({ panels: layout, order })); } catch { /* Layout persistence is an enhancement. */ }
    };
    const paint = () => {
      for (const item of panels) {
        const id = item.dataset.panelId;
        item.dataset.selected = String(Boolean(layout[id].selected));
        item.dataset.collapsed = String(Boolean(layout[id].collapsed));
        item.style.gridColumn = `span ${Math.max(3, Math.min(12, Number(layout[id].span) || 4))}`;
        let tools = item.querySelector('.panel-tools');
        if (!tools) {
          tools = document.createElement('div');
          tools.className = 'panel-tools';
          tools.innerHTML = `<button type="button" class="control icon-button" data-panel-action="select" aria-label="Select ${id} panel" aria-pressed="false">□</button><button type="button" class="control icon-button" data-panel-action="move-left" aria-label="Move ${id} panel left">←</button><button type="button" class="control icon-button" data-panel-action="move-right" aria-label="Move ${id} panel right">→</button><label class="panel-size"><span class="visually-hidden">${id} panel width</span><input type="range" min="3" max="12" step="1" value="${layout[id].span}" data-panel-size aria-label="Resize ${id} panel"></label><button type="button" class="control icon-button" data-panel-action="collapse" aria-label="Collapse ${id} panel" aria-expanded="true">−</button>`;
          item.querySelector('.panel-head')?.append(tools);
        }
        const collapse = item.querySelector('[data-panel-action="collapse"]');
        const select = item.querySelector('[data-panel-action="select"]');
        if (collapse) {
          collapse.setAttribute('aria-expanded', String(!layout[id].collapsed));
          collapse.setAttribute('aria-label', `${layout[id].collapsed ? 'Expand' : 'Collapse'} ${id} panel`);
          collapse.textContent = layout[id].collapsed ? '+' : '−';
        }
        if (select) select.setAttribute('aria-pressed', String(layout[id].selected));
        const size = item.querySelector('[data-panel-size]');
        if (size) size.value = layout[id].span;
      }
      for (const id of order) { const item = panels.find((entry) => entry.dataset.panelId === id); if (item) board.append(item); }
    };
    paint();
    $('#reset-layout').addEventListener('click', () => {
      try { localStorage.removeItem(layoutKey(route)); } catch { /* Layout reset still works in memory. */ }
      for (const id of Object.keys(defaults)) layout[id] = { ...defaults[id] };
      order.splice(0, order.length, ...Object.keys(defaults));
      paint();
      $('#layout-status').textContent = 'Default panel layout restored for this workspace.';
    });
    $('#save-layout').addEventListener('click', () => {
      persist();
      $('#layout-status').textContent = `Layout saved for ${route.replaceAll('-', ' ')}.`;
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
      $('#layout-status').textContent = `${id} panel ${control.dataset.panelAction.replace('-', ' ')}.`;
    });
    board.addEventListener('input', (event) => {
      if (!event.target.matches('[data-panel-size]')) return;
      const item = event.target.closest('.panel');
      layout[item.dataset.panelId].span = Number(event.target.value);
      paint(); persist();
      $('#layout-status').textContent = `${item.dataset.panelId} panel width updated.`;
    });
    $('#layout-status').textContent = 'Panel layout controls ready.';
  }

  function bindTags() {
    const selector = $('#final-version');
    selector.addEventListener('change', () => {
      selectedFinalVersion = Number(selector.value);
      for (const field of $$('[data-tag-field]')) field.value = finalTags[selectedFinalVersion][field.dataset.tagField];
      $('#tag-status').textContent = `Editing ${selectedFinalVersion === 1 ? 'Candidate A · final' : 'Reference'} metadata.`;
      $('#tag-title').textContent = selectedFinalVersion === 1 ? 'Candidate A · final' : 'Reference';
    });
    $('[data-tag-save]').addEventListener('click', () => {
      const values = Object.fromEntries($$('[data-tag-field]').map((field) => [field.dataset.tagField, field.value.trim()]));
      if (Object.values(values).some((value) => !value)) {
        $('#tag-status').textContent = 'Complete every metadata field before saving.';
        return;
      }
      finalTags[selectedFinalVersion] = values;
      $('#tag-status').textContent = `Saved tags for ${selectedFinalVersion === 1 ? 'Candidate A · final' : 'Reference'} in this demo session.`;
    });
  }

  function bindHotCues() {
    const grid = $('[data-warp-map="shared"]');
    $$('[data-hot-cue]').forEach((button) => button.addEventListener('click', () => {
      $$('[data-hot-cue]').forEach((cue) => cue.setAttribute('aria-pressed', cue === button));
      $('#cue-status').textContent = `Cue ${button.querySelector('.cue-letter').textContent} selected.`;
    }));
    grid.addEventListener('click', (event) => {
      const anchor = event.target.closest('[data-grid-anchor]');
      if (!anchor) return;
      arrangement.marker = Number(anchor.dataset.gridAnchor);
      $$('[data-grid-anchor]').forEach((item) => item.setAttribute('aria-pressed', item === anchor));
      $('#map-anchor-value').textContent = zero(arrangement.marker + 1);
      $('#map-anchor-offset').textContent = `${signed(arrangement.offsets[1][arrangement.marker])} ticks`;
    });
    $('#grid-toggle').addEventListener('click', (event) => {
      const pressed = event.currentTarget.getAttribute('aria-pressed') === 'true';
      event.currentTarget.setAttribute('aria-pressed', String(!pressed));
      event.currentTarget.textContent = `Beat grid ${pressed ? 'off' : 'on'}`;
      grid.classList.toggle('grid-hidden', pressed);
    });
    $('#grid-nudge').addEventListener('click', () => {
      const points = clips[1].points;
      const marker = arrangement.marker;
      const neighbor = points[marker + 1] === undefined ? 100 : points[marker + 1] + arrangement.offsets[1][marker + 1];
      arrangement.offsets[1][marker] = warp.offset(points[marker], arrangement.offsets[1][marker], 1, neighbor);
      const anchor = $(`[data-grid-anchor="${marker}"]`);
      anchor.style.setProperty('--x', `${points[marker] + arrangement.offsets[1][marker]}%`);
      $('#map-anchor-offset').textContent = `${signed(arrangement.offsets[1][marker])} ticks`;
    });
  }

  function bindAnalysis() {
    function paint() {
      const version = versions[analysisVersion];
      $('#spectrum').innerHTML = version.bars.map((value) => `<i style="--level:${value}%"></i>`).join('');
      $('#analysis-readings').innerHTML = `<div class="loudness"><dt>Integrated loudness</dt><dd>${version.integrated} <small>LUFS</small></dd></div>
        <div><dt>True peak</dt><dd>${version.peak} <small>dBTP</small></dd></div>
        <div><dt>Loudness range</dt><dd>${version.range} <small>LU</small></dd></div>
        <div><dt>Crest factor</dt><dd>${version.crest} <small>dB</small></dd></div>`;
      $$('[data-version]').forEach((button) => button.setAttribute('aria-pressed', Number(button.dataset.version) === analysisVersion));
    }
    $$('[data-version]').forEach((button) => button.addEventListener('click', () => { analysisVersion = Number(button.dataset.version); paint(); }));
    paint();
  }

  const routes = {
    'source-check': [sourceCheckPage, bindSourceCheck],
    restoration: [restorationEditorPage, () => {}],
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
    const title = nav.find((link) => link.hash === `#${route}`)?.textContent.trim() ?? 'Source Check';
    document.querySelector('#breadcrumb-stage').textContent = title;
    document.querySelector('#inspector-step').textContent = title;
    document.querySelector('#inspector-description').textContent = {
      'source-check': 'Read-only source verification',
      restoration: 'Synthetic repair modules',
      warp: 'Clip timing and shared map',
      'hot-cues-grid': 'Cues and beat-grid alignment',
      tags: 'Final-version metadata',
    }[route] ?? 'Local editor workspace';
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
      button.setAttribute('aria-label', collapsed ? 'Explorer' : 'Show Explorer');
      const collapseButton = document.querySelector('[data-sidebar-collapse]');
      collapseButton.setAttribute('aria-expanded', String(collapsed));
      collapseButton.setAttribute('aria-label', collapsed ? 'Collapse Explorer' : 'Expand Explorer');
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
        layoutStatus.textContent = 'Workspace layout controls are ready.';
      }
    }
  }));
  document.querySelector('[data-sidebar-collapse]').addEventListener('click', (event) => {
    const expanded = event.currentTarget.getAttribute('aria-expanded') === 'true';
    shell.dataset.sidebarCollapsed = String(expanded);
    event.currentTarget.setAttribute('aria-expanded', String(!expanded));
    event.currentTarget.setAttribute('aria-label', expanded ? 'Expand Explorer' : 'Collapse Explorer');
    const button = document.querySelector('[data-activity-action="sidebar"]');
    button.setAttribute('aria-pressed', String(!expanded));
    button.classList.toggle('is-active', !expanded);
  });
  document.querySelector('[data-inspector-hide]').addEventListener('click', (event) => {
    const visible = event.currentTarget.getAttribute('aria-pressed') === 'true';
    shell.dataset.inspectorVisible = String(!visible);
    event.currentTarget.setAttribute('aria-pressed', String(!visible));
    event.currentTarget.setAttribute('aria-label', visible ? 'Show inspector' : 'Hide inspector');
    const button = document.querySelector('[data-activity-action="inspector"]');
    button.setAttribute('aria-pressed', String(!visible));
    button.classList.toggle('is-active', !visible);
  });
  document.querySelector('[data-inspector-collapse]').addEventListener('click', (event) => {
    const expanded = event.currentTarget.getAttribute('aria-expanded') === 'true';
    shell.dataset.inspectorCollapsed = String(expanded);
    event.currentTarget.setAttribute('aria-expanded', String(!expanded));
    event.currentTarget.textContent = expanded ? '+' : '−';
    event.currentTarget.setAttribute('aria-label', expanded ? 'Expand inspector' : 'Collapse inspector');
  });
  document.querySelectorAll('.inspector-heading [data-inspector-dock]').forEach((button) => button.addEventListener('click', () => {
    shell.dataset.inspectorSide = button.dataset.inspectorDock;
    document.querySelector('#inspector-description').textContent = `Docked ${button.dataset.inspectorDock}`;
  }));
  document.querySelector('#inspector-size').addEventListener('input', (event) => {
    shell.style.setProperty('--inspector-size', `${event.currentTarget.value}px`);
    document.querySelector('#inspector-size-value').textContent = `${event.currentTarget.value} px`;
  });
  window.addEventListener('hashchange', () => navigate(true));
  navigate();
})();
