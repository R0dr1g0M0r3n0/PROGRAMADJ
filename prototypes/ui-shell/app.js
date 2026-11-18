(() => {
  'use strict';

  const { transport, filterTracks, samples, warp } = globalThis.CrossMusicDemo;
  const main = document.querySelector('main');
  const nav = [...document.querySelectorAll('[data-workspace]')];
  const footer = document.querySelector('#footer-context');
  const $ = (selector, root = main) => root.querySelector(selector);
  const $$ = (selector, root = main) => [...root.querySelectorAll(selector)];

  const icons = {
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
    arrow: 'M4 12h15m-6-6 6 6-6 6',
    search: 'M15.5 15.5 21 21M17 10.5a6.5 6.5 0 11-13 0 6.5 6.5 0 0113 0Z',
  };
  function icon(name) {
    return `<svg class="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="${icons[name]}"/></svg>`;
  }
  nav.forEach((link) => {
    $('.nav-icon', link).innerHTML = icon(link.hash.slice(1));
  });

  const tracks = [
    { title: 'Night Transit', artist: 'Mara Vale', key: '8A', bpm: 128, duration: 228, type: 'Deep House', seed: 3, hue: 170 },
    { title: 'Low Current', artist: 'Static Palm', key: '9A', bpm: 124, duration: 252, type: 'Dub Techno', seed: 12, hue: 217 },
    { title: 'Glass Recall', artist: 'Fallow System', key: '7A', bpm: 132, duration: 216, type: 'Breaks', seed: 22, hue: 37 },
    { title: 'After the Signal', artist: 'Mara Vale', key: '8B', bpm: 126, duration: 244, type: 'Deep House', seed: 31, hue: 281 },
    { title: 'Silver Boundary', artist: 'Inland Relay', key: '6A', bpm: 130, duration: 232, type: 'Techno', seed: 42, hue: 343 },
  ];
  const playlists = [
    { id: 'all', name: 'All tracks', items: tracks },
    { id: 'opening', name: 'Opening set', items: [tracks[0], tracks[1], tracks[3]] },
    { id: 'late', name: 'Late session', items: [tracks[2], tracks[0], tracks[4]] },
  ];
  let trackIndex = 0;
  const track = () => tracks[trackIndex];
  const cues = [
    { letter: 'A', label: 'Mix in', fraction: 0, tint: 'jade' },
    { letter: 'B', label: 'Bass in', fraction: 30 / 228, tint: 'sky' },
    { letter: 'C', label: 'Breakdown', fraction: 90 / 228, tint: 'lilac' },
    { letter: 'D', label: 'Drop', fraction: 120 / 228, tint: 'gold' },
    { letter: 'E', label: 'Mix out', fraction: 180 / 228, tint: 'rose' },
  ];
  const phrases = [
    [0, 'Intro', 'jade'], [30, 'Groove', 'sky'], [90, 'Breakdown', 'lilac'],
    [120, 'Drop', 'gold'], [180, 'Outro', 'rose'],
  ];
  const issues = [
    { name: 'Lead-in click', time: 4.28, kind: 'Click', start: 12, description: 'A short impulse against low-level groove noise.' },
    { name: 'Tonal hum', time: 12.64, kind: 'Hum', start: 29, description: 'A narrow low-frequency band beneath the intro.' },
    { name: 'Transient cluster', time: 28.91, kind: 'Clicks', start: 65, description: 'Three impulses near a strong musical transient.' },
  ];
  const clips = [
    { name: 'Kick reference', left: 0, width: 100, points: [10, 36, 60, 83], color: 'sky' },
    { name: 'Night Transit', left: 12.5, width: 75, points: [9, 30, 57, 81], color: 'jade' },
    { name: 'Percussion loop', left: 25, width: 50, points: [12, 34, 67, 88], color: 'lilac' },
  ];
  const versions = [
    { name: 'Reference', integrated: '−12.8', peak: '−1.4', range: '5.2', crest: '12.0', bars: [13, 23, 34, 39, 42, 57, 62, 70, 59, 52, 47, 35, 30, 29, 25, 17, 12, 9] },
    { name: 'Candidate A', integrated: '−10.2', peak: '−0.8', range: '4.6', crest: '10.6', bars: [16, 28, 40, 45, 50, 62, 73, 78, 69, 60, 54, 42, 33, 28, 25, 20, 15, 10] },
  ];

  const dj = { time: 67.5, zoom: 1, view: { start: 0, end: 228 }, cue: -1, loop: null, grid: true, running: false, frame: null };
  const library = { query: '', genre: '', playlist: playlists[0] };
  const restore = { issue: 0, preview: false, reviewed: new Set() };
  const arrangement = { clip: 1, marker: 1, offsets: clips.map(({ points }) => points.map(() => 0)) };
  const sample = { index: 8, editor: samples.createEditor([-4, 8, 25, 37, 31, 16, -11, -35, 86, -47, -30, -1, 20, 33, 29, 12, -8]) };
  let analysisVersion = 0;
  let active = '';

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

  function recordArt(item) {
    return `<span class="record-art" style="--record-hue:${item.hue}" aria-hidden="true"></span>`;
  }

  function page(id, title, description, { label, name, detail, item, specs = [] }) {
    return `<header class="page-head">
      <div class="page-title">
        <h1 id="${id}" tabindex="-1">${title}</h1><p class="intro">${description}</p>
      </div>
      <div class="workspace-source">
        ${item ? recordArt(item) : `<span class="source-icon">${icon(id)}</span>`}
        <div class="source-identity">
          <span class="eyebrow">${label}</span><strong>${name}</strong><span>${detail}</span>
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
    return `${page('dj-preparation', 'DJ Preparation', 'Set cue points, check phrasing, and rehearse a mix on the beat grid.', {
      label: 'Loaded track', name: item.title, detail: `${item.artist} · ${item.type}`, item,
      specs: [['Tempo', `${item.bpm.toFixed(2)} BPM`], ['Key', item.key], ['Length', time(item.duration)]],
    })}
      <div class="work-grid">
        <section class="panel deck" aria-labelledby="deck-title">
          <header class="panel-head deck-head"><div><h2 id="deck-title">Waveform</h2><span>Frequency view</span></div>
            <div class="inline-controls"><button id="toggle-grid" class="control" aria-pressed="${dj.grid}">${icon('grid')} Grid</button>
            <div class="zoom-group" role="group" aria-label="Waveform zoom">
              <button id="zoom-out" class="control icon-button" aria-label="Zoom out">${icon('minus')}</button>
              <output id="zoom-level">${dj.zoom}×</output>
              <button id="zoom-in" class="control icon-button" aria-label="Zoom in">${icon('plus')}</button>
            </div></div>
          </header>
          <div id="deck-stage" class="deck-stage"></div>
          <div class="deck-seek"><label for="seek">Seek</label><input id="seek" type="range" min="0" max="${item.duration}" step="0.1"><span>${time(item.duration)}</span></div>
          <div class="overview" aria-label="Full-track overview"><div id="overview-window"></div>${waveform({ seed: item.seed, size: 385, mode: 'overview' })}</div>
          <div class="transport">
            <div class="inline-controls">
              <button id="restart" class="control icon-button" aria-label="Return to track start">${icon('restart')}</button>
              <button id="play-toggle" class="control primary" aria-label="Play demo timeline">${icon('play')} <span>Play</span></button>
              <button id="loop-toggle" class="control" aria-pressed="${Boolean(dj.loop)}">${icon('loop')} Loop</button>
            </div>
            <div class="transport-clock"><span class="eyebrow">Position</span><output id="play-position" aria-live="off"></output><span id="bar-position"></span></div>
          </div>
        </section>
        <div class="inspector-stack">
          <section class="panel cue-panel" aria-label="Hot cues">
            ${panel('Hot cues', '05 markers')}
            <div class="cue-list">${cues.map((cue, i) => `
              <button class="cue-row" data-cue="${i}" aria-pressed="${dj.cue === i}">
                <span class="cue-letter ${cue.tint}">${cue.letter}</span>
                <span class="cue-name">${cue.label}<small>Bar ${barTime(cueSeconds(i), item.bpm)}</small></span>
                <span class="cue-time">${time(cueSeconds(i))}</span>
              </button>`).join('')}</div>
            <p class="panel-note">Select a cue to move the playhead.</p>
          </section>
          <section class="panel mix-panel" aria-label="Grid and loop">
            ${panel('Grid & loop', '4 / 4')}
            <dl class="data-lines"><div><dt>Grid origin</dt><dd>1.1 <span>· 00:00</span></dd></div>
            <div><dt>Loop region</dt><dd id="loop-readout"></dd></div></dl>
            <div class="band-key"><span><i class="low"></i> Low</span><span><i class="mid"></i> Mid</span><span><i class="high"></i> High</span></div>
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
    stage.setAttribute('aria-label', 'Track waveform and beat grid');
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
    const word = dj.running ? 'Pause' : 'Play';
    if (button.textContent.trim() !== word) {
      button.innerHTML = `${icon(dj.running ? 'pause' : 'play')} <span>${word}</span>`;
      button.setAttribute('aria-label', `${word} demo timeline`);
    }
    $('#loop-toggle').setAttribute('aria-pressed', dj.loop !== null);
    $('#loop-readout').textContent = dj.loop ? `${time(dj.loop.start)} → ${time(dj.loop.end)}` : 'Off';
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

  function libraryPage() {
    return `${page('library', 'Library', 'Browse playlists and choose a track for DJ Preparation.', {
      label: 'Demo collection', name: 'Night Transit Session', detail: `${tracks.length} tracks · ${playlists.length - 1} playlists`,
    })}
      <div class="work-grid library-grid">
        <section class="panel library-panel" aria-label="Track collection">
          <header class="panel-head"><h2 id="collection-title">Track collection</h2><span>Demo tracks</span></header>
          <div id="playlist-filters" class="playlist-shelf" role="group" aria-label="Playlists">
            <span class="eyebrow" aria-hidden="true">Playlists</span>
            <div class="inline-controls">${playlists.map(({ id, name, items }) => `
              <button type="button" class="playlist-choice" data-playlist="${id}" aria-pressed="${library.playlist.id === id}">
                ${name} <span aria-hidden="true">${items.length}</span>
              </button>`).join('')}</div>
          </div>
          <div class="filter-bar">
            <label class="filter-field" for="track-search"><span>Search tracks</span><span class="search-input">${icon('search')}<input id="track-search" type="search" placeholder="Title, artist, or key"></span></label>
            <label class="filter-field" for="genre-filter"><span>Genre</span><select id="genre-filter">
              <option value="">All genres</option>${[...new Set(tracks.map((item) => item.type))].map((genre) => `<option>${genre}</option>`).join('')}
            </select></label>
          </div>
          <div class="table-wrap"><table>
            <thead><tr><th scope="col">Track</th><th scope="col">Tempo</th><th scope="col">Key</th><th scope="col">Length</th></tr></thead>
            <tbody id="track-rows"></tbody>
          </table></div>
          <p id="library-count" role="status" class="panel-note"></p>
        </section>
        <section class="panel collection-inspector" aria-label="Listening desk">
          ${panel('Listening desk', 'Selected track')}
          <div id="library-detail" class="inside"></div>
          <div class="panel-actions"><button id="open-deck" class="control primary">Open in DJ Preparation ${icon('arrow')}</button></div>
          <div id="library-order" class="listening-order inside"></div>
        </section>
      </div>`;
  }

  function selectTrack(index) {
    if (trackIndex === index) return;
    trackIndex = index;
    Object.assign(dj, { time: 0, cue: -1, loop: null, zoom: 1, view: { start: 0, end: track().duration } });
  }

  function bindLibrary() {
    const search = $('#track-search');
    const genre = $('#genre-filter');
    search.value = library.query;
    genre.value = library.genre;

    function drawTracks() {
      const { items, name } = library.playlist;
      const matches = filterTracks(items, library.query).filter((item) => !library.genre || item.type === library.genre);
      $('#collection-title').textContent = name;
      $('#track-rows').innerHTML = matches.length ? matches.map((item) => {
        const index = tracks.indexOf(item);
        return `<tr class="${index === trackIndex ? 'selected' : ''}"><td>
          <button class="track-choice" data-track="${index}" aria-pressed="${index === trackIndex}">
            ${recordArt(item)}<span><strong>${item.title}</strong><small>${item.artist} · ${item.type}</small></span>
          </button>
          </td><td>${item.bpm}</td><td><span class="key-value">${item.key}</span></td><td>${time(item.duration)}</td></tr>`;
      }).join('') : '<tr><td colspan="4" class="empty">No matching tracks. Clear the search or choose another genre.</td></tr>';
      $('#library-count').textContent = `${matches.length} of ${items.length} tracks · ${name}`;
    }

    function drawListeningDesk() {
      const item = track();
      $('#library-detail').innerHTML = `<div class="listening-track">${recordArt(item)}
        <div><h3>${item.title}</h3><p>${item.artist} · ${item.type}</p></div></div>
        <div class="thumbnail-wave">${waveform({ seed: item.seed, size: 210 })}</div>
        <dl class="data-lines"><div><dt>Tempo</dt><dd>${item.bpm} BPM</dd></div>
        <div><dt>Key</dt><dd>${item.key}</dd></div><div><dt>Length</dt><dd>${time(item.duration)}</dd></div></dl>`;

      const { id, items, name } = library.playlist;
      const position = items.indexOf(item);
      const next = position < 0 ? [] : items.slice(position + 1, position + 3);
      $('#library-order').innerHTML = `<div><h3>${id === 'all' ? 'Next in collection' : 'Next in playlist'}</h3>
        <p class="order-note">Order preview · no playback</p></div>
        ${next.length ? `<ol>${next.map((entry) => `
          <li><div class="order-entry">
            <span><strong>${entry.title}</strong><small>${entry.artist}</small></span>
            <time datetime="PT${entry.duration}S">${time(entry.duration)}</time>
          </div></li>`).join('')}</ol>` :
          `<p>${position < 0 ? `The selected track is not in ${name}.` : 'No tracks follow this selection.'}</p>`}`;
    }
    search.addEventListener('input', () => { library.query = search.value; drawTracks(); });
    genre.addEventListener('change', () => { library.genre = genre.value; drawTracks(); });
    $('#playlist-filters').addEventListener('click', (event) => {
      const nextId = event.target.closest('[data-playlist]')?.dataset.playlist;
      const nextPlaylist = playlists.find(({ id }) => id === nextId);
      if (!nextPlaylist || nextPlaylist === library.playlist) return;
      library.playlist = nextPlaylist;
      $$('[data-playlist]').forEach((choice) => choice.setAttribute('aria-pressed', choice.dataset.playlist === nextId));
      drawTracks();
      drawListeningDesk();
    });
    $('#track-rows').addEventListener('click', (event) => {
      const button = event.target.closest('[data-track]');
      if (!button) return;
      selectTrack(Number(button.dataset.track));
      drawTracks();
      drawListeningDesk();
      $(`[data-track="${trackIndex}"]`).focus();
    });
    $('#open-deck').addEventListener('click', () => { location.hash = 'dj-preparation'; });
    drawTracks();
    drawListeningDesk();
  }

  function restorationPage() {
    return `${page('restoration', 'Restoration', 'Inspect marked events and compare two synthetic views of a vinyl transfer.', {
      label: 'Review source', name: 'Vinyl Transfer', detail: 'Demo take · 40-second excerpt',
      specs: [['Marked events', zero(issues.length)]],
    })}
      <div class="work-grid">
        <section class="panel" aria-label="Restoration preview">
          ${panel('Vinyl transfer · Demo take', '40 s excerpt')}
          <div class="sub-toolbar" role="group" aria-label="Transfer view">
            <button class="control" data-preview="false">Source view</button><button class="control" data-preview="true">Treatment preview</button>
          </div>
          <div class="restore-stage" id="restore-stage"></div>
          <div class="inside issue-context" id="issue-context"></div>
        </section>
        <section class="panel" aria-label="Issue map">
          ${panel('Issue map', '03 events')}
          <div class="cue-list">${issues.map((issue, i) => `<button class="cue-row" data-issue="${i}">
            <span class="cue-letter gold">${zero(i + 1)}</span>
            <span class="cue-name">${issue.name}<small>${issue.kind}</small></span>
            <span class="cue-time">${time(issue.time, true)}</span></button>`).join('')}</div>
          <div class="panel-actions"><button id="review-issue" class="control"></button></div>
          <p class="panel-note" id="review-count" role="status"></p>
        </section>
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
      $('#issue-context').innerHTML = `<p class="eyebrow">${restore.preview ? 'Illustrative treatment' : 'Synthetic source'} <span>·</span> ${time(issue.time, true)}</p>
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
      <section class="panel arrangement" aria-label="Arrangement">
        ${panel('Arrangement', '128 BPM · 4 / 4')}
        <div class="arrangement-axis"><span></span><div><span>1.1</span><span>5.1</span><span>9.1</span><span>13.1</span><span>17.1</span></div></div>
        ${clips.map((clip, i) => `<div class="arrangement-row">
          <span class="lane-label"><small>${zero(i + 1)}</small>${i === 0 ? 'Reference' : i === 1 ? 'Deck A' : 'Layer'}</span>
          <div class="clip-lane"><button class="clip-button ${clip.color}" data-clip="${i}" style="--x:${clip.left}%;--w:${clip.width}%">
            <span>${clip.name}</span>${waveform({ seed: 6 + i * 3, mode: 'neutral', size: 160 })}</button></div>
        </div>`).join('')}
      </section>
      <div class="work-grid lower">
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
      </div>`;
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
      <div class="work-grid">
        <section class="panel" aria-label="Sample waveform">
          ${panel('Sample waveform', '17 samples · extreme zoom')}
          <div class="sub-toolbar sample-toolbar"><span class="mode-label">${icon('sample-repair')} Pencil</span>
            <span>Synthetic impulse · normalized amplitude</span>
          </div>
          <div class="sample-stage"><div class="sample-axis" aria-hidden="true"><span>+100</span><span>0</span><span>−100</span></div>
            <div id="sample-plot" aria-hidden="true"><svg id="sample-svg" viewBox="0 0 1000 300" preserveAspectRatio="none"></svg></div>
          </div>
          <div class="sample-ruler" aria-hidden="true"><span>000</span><span>004</span><span>008</span><span>012</span><span>016</span></div>
          <p class="panel-note">Draw on the waveform, or select a sample and adjust its amplitude with the arrow keys.</p>
        </section>
        <section class="panel" aria-label="Sample controls">
          ${panel('Sample controls', 'Non-audio data')}
          <div class="inside sample-controls">
            <label class="filter-field" for="sample-index"><span>Sample index</span><select id="sample-index">
              ${sample.editor.values.map((_, i) => `<option value="${i}">${zero(i, 3)}</option>`).join('')}</select></label>
            <label for="sample-value">Amplitude</label>
            <div class="sample-value-line"><input type="range" id="sample-value" min="-100" max="100" step="1"><output id="sample-readout" for="sample-value"></output></div>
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
      <div class="work-grid">
        <section class="panel" aria-label="Spectrum profile">
          ${panel('Spectrum profile', 'Static fixture')}
          <div class="sub-toolbar" role="group" aria-label="Version">
            ${versions.map((version, i) => `<button class="control" data-version="${i}">${version.name}</button>`).join('')}
          </div>
          <div class="spectrum-stage">
            <div class="spectrum-scale" aria-hidden="true"><span>0 dB</span><span>−20</span><span>−40</span><span>−60</span></div>
            <div class="spectrum" id="spectrum" aria-hidden="true"></div>
            <div class="spectrum-axis" aria-hidden="true"><span>25 Hz</span><span>100</span><span>500</span><span>2 kHz</span><span>10 kHz</span></div>
          </div>
          <p class="panel-note">The profile illustrates the layout. It is not generated from sound.</p>
        </section>
        <section class="panel" aria-label="Version readings">
          ${panel('Version readings', 'Fixture values')}
          <div class="inside meter-inspector" id="analysis-readings"></div>
        </section>
      </div>`;
  }

  function bindAnalysis() {
    function paint() {
      const version = versions[analysisVersion];
      $('#spectrum').innerHTML = version.bars.map((value) => `<i style="--level:${value}%"></i>`).join('');
      $('#analysis-readings').innerHTML = `<h3>${version.name}</h3>
        <div class="loudness"><span class="eyebrow">Integrated loudness</span><div>${version.integrated} <small>LUFS</small></div></div>
        <dl class="data-lines"><div><dt>True peak</dt><dd>${version.peak} dBTP</dd></div>
        <div><dt>Loudness range</dt><dd>${version.range} LU</dd></div>
        <div><dt>Crest factor</dt><dd>${version.crest} dB</dd></div></dl>`;
      $$('[data-version]').forEach((button) => button.setAttribute('aria-pressed', Number(button.dataset.version) === analysisVersion));
    }
    $$('[data-version]').forEach((button) => button.addEventListener('click', () => { analysisVersion = Number(button.dataset.version); paint(); }));
    paint();
  }

  const routes = {
    library: [libraryPage, bindLibrary],
    'dj-preparation': [djPage, bindDj],
    restoration: [restorationPage, bindRestoration],
    warp: [warpPage, bindWarp],
    'sample-repair': [samplePage, bindSample],
    analysis: [analysisPage, bindAnalysis],
  };
  let cleanUp = null;

  function navigate(moveFocus = false) {
    const hash = location.hash.slice(1);
    if (hash === 'workspace' && active) return;
    const route = Object.hasOwn(routes, hash) ? hash : 'dj-preparation';
    if (route === active) return;
    if (active === 'dj-preparation') stop();
    cleanUp?.();
    active = route;
    for (const link of nav) {
      if (link.hash === `#${route}`) {
        link.setAttribute('aria-current', 'page');
        footer.textContent = link.textContent.trim();
      } else link.removeAttribute('aria-current');
    }
    const [view, bind] = routes[route];
    main.innerHTML = view();
    cleanUp = bind();
    if (moveFocus) {
      $('h1').focus({ preventScroll: true });
      window.scrollTo(0, 0);
    }
  }

  window.addEventListener('hashchange', () => navigate(true));
  navigate();
})();
