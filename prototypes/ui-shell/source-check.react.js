(() => {
  'use strict';

  const { createElement: h, useEffect, useState } = React;
  const labels = ['24 kHz', '20 kHz', '10 kHz', '1 kHz', '0 Hz'];
  const SPEK_PALETTE = [
    '#1c104d', '#2d2ca8', '#1a73d1', '#14c9dc', '#38d56b', '#f6ed59',
  ];

  function formatTime(seconds) {
    const minutes = Math.floor(seconds / 60).toString().padStart(2, '0');
    const remainder = Math.floor(seconds % 60).toString().padStart(2, '0');
    return `${minutes}:${remainder}`;
  }

  function spectralBand(row, center, width) {
    return Math.exp(-Math.pow((row - center) / width, 2));
  }

  function energyAt(column, row) {
    const lowHarmonic = spectralBand(row, 8 + Math.sin(column * 0.16) * 1.4, 1.05);
    const midHarmonic = spectralBand(row, 27 + Math.sin(column * 0.045) * 3.2, 1.8);
    const highTexture = spectralBand(row, 48 + Math.sin(column * 0.075) * 4, 2.2);
    const grain = ((column * 17 + row * 31 + column * row * 7) % 23) / 23;
    const transient = column % 19 < 2 && grain > 0.28 ? 0.42 : 0;
    return Math.min(1, lowHarmonic * 0.68 + midHarmonic * 0.46 + highTexture * 0.31 + transient + grain * 0.11);
  }

  function Spectrogram({ source }) {
    const columns = 256;
    const rows = 64;
    const timeLabels = Array.from({ length: 8 }, (_, index) =>
      formatTime(Math.round(source.duration * index / 7)));
    const tiles = [];
    for (let column = 0; column < columns; column += 1) {
      for (let row = 0; row < rows; row += 1) {
        const energy = energyAt(column, row);
        if (energy < 0.08) continue;
        const tint = SPEK_PALETTE[Math.min(SPEK_PALETTE.length - 1, Math.floor(energy * SPEK_PALETTE.length))];
        tiles.push(h('rect', {
          key: `${column}-${row}`,
          x: column * (1000 / columns),
          y: row * (300 / rows),
          width: 1000 / columns,
          height: 300 / rows,
          fill: tint,
          opacity: (0.14 + energy * 0.78).toFixed(2),
        }));
      }
    }

    return h('div', { className: 'spectrogram-frame' },
      h('div', {
        className: 'spectrogram-axis-y',
        role: 'group',
        'aria-label': 'Escala de frecuencia de 0 Hz a 24 kHz',
      },
        labels.map((label) => h('span', { key: label }, label))),
      h('svg', {
        className: 'spectrogram',
        'data-column-count': columns,
        'data-frequency-bin-count': rows,
        viewBox: '0 0 1000 300',
        preserveAspectRatio: 'none',
        role: 'img',
        'aria-label': `Espectrograma de frecuencias de 0 Hz a 24 kHz; ilustración sintética, no generada a partir del audio; ${formatTime(source.duration)}`,
      },
      h('rect', { width: 1000, height: 300, fill: '#000000' }),
      h('g', { className: 'spectrogram-grid', 'aria-hidden': 'true' },
        Array.from({ length: 9 }, (_, index) => h('line', {
          key: `vertical-${index}`, x1: index * 125, x2: index * 125, y1: 0, y2: 300,
        })),
        Array.from({ length: 6 }, (_, index) => h('line', {
          key: `horizontal-${index}`, x1: 0, x2: 1000, y1: index * 60, y2: index * 60,
        }))),
      h('g', null, tiles)),
      h('div', { className: 'spectrogram-axis-x', 'aria-hidden': 'true' },
        timeLabels.map((label) => h('span', { key: label }, label))),
      h('div', { className: 'spectrogram-db-scale', 'aria-label': 'Escala de intensidad en decibelios' },
        ['0 dB', '−20 dB', '−40 dB', '−60 dB', '−80 dB', '−100 dB', '−120 dB']
          .map((label) => h('span', { key: label }, label))),
      h('div', {
        className: 'spectrogram-color-legend',
        role: 'img',
        'aria-label': 'Intensidad de menor a mayor: violeta, azul, cian, verde y amarillo',
      }));
  }

  function SourceFacts({ source }) {
    return h('section', { className: 'source-fact-strip', 'aria-label': 'Datos del archivo de demostración sintético y del códec; formatos de archivo como WAV, MP3, FLAC y MIDI' },
      h('nav', { className: 'source-check-breadcrumb', 'aria-label': 'Ruta absoluta sintética del archivo de demostración; no es un archivo local', 'data-testid': 'source-check-breadcrumb' },
        h('span', null, `/synthetic-media/${source.folderPath}/${source.filename}`)),
      h('div', { className: 'source-fact-lead' },
        h('span', { className: 'source-fact-kicker' }, 'ARCHIVO DE ORIGEN · ARCHIVO DE PRUEBA SINTÉTICO'),
        h('h1', { id: 'source-check-title' }, source.filename),
        h('p', null, `${source.artist} · ${source.type} · ${formatTime(source.duration)}`)),
      h('dl', { className: 'codec-facts' },
        h('div', null, h('dt', null, 'Contenedor'), h('dd', null, 'WAV')),
        h('div', null, h('dt', null, 'Códec actual'), h('dd', null, 'PCM')),
        h('div', null, h('dt', null, 'Profundidad de bits'), h('dd', null, '24 bits')),
        h('div', null, h('dt', null, 'Frecuencia de muestreo'), h('dd', null, '44,1 kHz')),
        h('div', null, h('dt', null, 'Canales'), h('dd', null, 'Estéreo')),
        h('div', null, h('dt', null, 'Tasa de bits'), h('dd', null, '2,117 kb/s'))));
  }

  function ProvenanceNote() {
    return h('aside', { className: 'provenance-note', 'aria-label': 'Nota sobre la procedencia con pérdida' },
      h('span', { className: 'provenance-mark', 'aria-hidden': 'true' }, '?'),
      h('div', null,
        h('strong', null, 'Posible procedencia con pérdida'),
        h('p', null, 'Desconocida · que el códec actual sea PCM/WAV no demuestra que el origen nunca se haya convertido desde un formato con pérdida, como MP3.'),
      ),
      h('span', { className: 'provenance-state' }, 'INDETERMINADA'));
  }

  function SyntheticPlayer({ duration, filename }) {
    const [playing, setPlaying] = useState(false);
    const [current, setCurrent] = useState(0);
    const [volume, setVolume] = useState(68);
    const [muted, setMuted] = useState(false);

    useEffect(() => {
      if (!playing) return undefined;
      const timer = window.setInterval(() => {
        setCurrent((value) => Math.min(value + 1, duration));
      }, 1000);
      return () => window.clearInterval(timer);
    }, [playing, duration]);

    useEffect(() => {
      setPlaying(false);
      setCurrent(0);
    }, [filename]);

    useEffect(() => {
      if (current >= duration) setPlaying(false);
    }, [current]);

    const status = playing
      ? 'Línea de tiempo sintética en marcha: no se reproduce audio.'
      : current >= duration
        ? 'La línea de tiempo sintética ha terminado — no se ha reproducido audio.'
        : 'En pausa — no se reproduce audio.';

    return h('section', { className: 'synthetic-player', 'aria-label': 'Reproductor de demostración sintética' },
      h('div', { className: 'player-heading' },
        h('strong', null, 'Reproductor de demostración sintética'),
        h('span', null, 'LÍNEA DE TIEMPO VISUAL · SIN AUDIO')),
      h('div', { className: 'player-controls' },
        h('button', {
          type: 'button', className: 'control primary player-toggle',
          'aria-label': playing ? 'Pausar demostración sintética' : 'Reproducir demostración sintética',
          'aria-pressed': playing,
          onClick: () => setPlaying((value) => !value),
        }, playing ? 'Ⅱ  Pausar' : '▶  Reproducir'),
        h('label', { className: 'player-seek' },
          h('span', { className: 'visually-hidden' }, 'Buscar posición en la demostración sintética'),
          h('input', {
            type: 'range', min: 0, max: duration, value: current,
            'aria-label': 'Buscar posición en la demostración sintética',
            onChange: (event) => setCurrent(Number(event.target.value)),
          })),
        h('output', { className: 'player-time', 'aria-live': 'off' }, `${formatTime(current)} / ${formatTime(duration)}`),
        h('div', { className: 'player-volume' },
          h('button', {
            type: 'button', className: 'control icon-button',
            'aria-label': muted ? 'Activar sonido de la demostración sintética' : 'Silenciar demostración sintética',
            'aria-pressed': muted,
            onClick: () => setMuted((value) => !value),
          }, muted ? '×' : '◖'),
          h('label', { className: 'volume-slider' },
            h('span', { className: 'visually-hidden' }, 'Volumen'),
            h('input', {
              type: 'range', min: 0, max: 100, value: volume,
              'aria-label': 'Volumen',
              onChange: (event) => setVolume(Number(event.target.value)),
            })),
          h('output', { className: 'volume-value' }, muted ? 'Silenciada' : `${volume}%`))),
      h('p', { className: 'player-status', role: 'status', 'data-testid': 'synthetic-player-state' }, status));
  }

  function SourceCheck({ source }) {
    return h('div', { className: 'source-check-view', 'aria-labelledby': 'source-check-title' },
      h(SourceFacts, { source }),
      h(ProvenanceNote),
      h('section', { className: 'spectrogram-section', 'aria-labelledby': 'spectrogram-title' },
        h('header', { className: 'spectrogram-heading' },
          h('div', null,
            h('h2', { id: 'spectrogram-title' }, 'Análisis de frecuencias'),
            h('span', null, `FRECUENCIA LOGARÍTMICA · 20 Hz—20 kHz · ${formatTime(source.duration)}`)),
          h('span', { className: 'spectrogram-badge' }, 'DATOS ILUSTRATIVOS')),
        h('div', { className: 'source-quality-fact', 'data-quality-state': source.quality.id },
          h('strong', null, source.quality.label), h('span', null, source.quality.evidence)),
        h(Spectrogram, { source }),
        h('div', { className: 'spectrogram-legend', 'aria-label': 'Bandas de frecuencia' },
          h('span', null, h('i', { className: 'legend-low' }), 'Graves'),
          h('span', null, h('i', { className: 'legend-mid' }), 'Medios'),
          h('span', null, h('i', { className: 'legend-high' }), 'Agudos'),
          h('span', { className: 'spectrogram-caption' }, 'Solo ilustrativo · no se genera a partir del audio'))),
      h(SyntheticPlayer, { duration: source.duration, filename: source.filename }));
  }

  function mount(target, initialSource) {
    const root = ReactDOM.createRoot(target);
    root.render(h(SourceCheck, { source: initialSource }));
    return {
      update(source) {
        root.render(h(SourceCheck, { source }));
      },
      unmount() {
        root.unmount();
      },
    };
  }

  window.CrossMusicSourceCheck = { mount };
})();
