'use strict';

(() => {
  const { createElement: h, useEffect, useRef, useState } = React;
  const handler = window.webkit?.messageHandlers?.restoration;
  const send = createRestorationBridge(handler && ((message) => handler.postMessage(message)));
  const fftSizes = Array.from({ length: 11 }, (_, index) => 2 ** (index + 4));
  const spectrumColors = [
    [8, 14, 28], [14, 28, 58], [24, 62, 112], [44, 112, 190],
    [82, 157, 232], [211, 96, 48], [245, 171, 72], [255, 225, 150],
  ];

  function clock(seconds) {
    const milliseconds = Math.round(Math.abs(seconds ?? 0) * 1000);
    const minutes = Math.floor(milliseconds / 60000);
    const remainder = (milliseconds % 60000 / 1000).toFixed(3).padStart(6, '0');
    return (seconds < 0 ? '−' : '') + minutes + ':' + remainder;
  }

  function stepTitle(step) {
    const filter = step?.lowPass?.settings;
    return filter ? (filter.cutoffHz + ' Hz · FFT ' + filter.framing.fftSize + ' · ' + filter.framing.overlap + '×') : '';
  }

  function binMagnitude(values, offset, bin, spectrum) {
    const edge = bin === 0 || bin === spectrum.binCount - 1;
    return Math.hypot(values[offset], values[offset + 1]) * (edge ? 2 : 4) / spectrum.fftSize;
  }

  function clamp(value, minimum, maximum) {
    return Math.min(maximum, Math.max(minimum, value));
  }

  // Share the exact raster geometry between pixels, canvas size and frequency labels.
  function visibleBins(spectrum, zoom) {
    return Math.min(spectrum.binCount, Math.max(2,
      Math.round(spectrum.binCount / clamp(zoom, 1, 8))));
  }

  function wheelPixels(event) {
    if (event.ctrlKey || event.metaKey || !Number.isFinite(event.deltaY)) return 0;
    const unit = event.deltaMode === 0 ? 1 : event.deltaMode === 1 ? 16
      : event.deltaMode === 2 ? Math.max(1, event.currentTarget.clientHeight) : 0;
    // Bound before multiplying so even finite extreme inputs cannot overflow.
    return clamp(event.deltaY, -10000, 10000) * unit;
  }

  // Match the discrete renderer palette and its 0.72 power curve, not a decorative gradient.
  const spectrumGradient = 'linear-gradient(to top, ' + spectrumColors.map((color, index) => {
    const start = Math.pow(index / (spectrumColors.length - 1), 1 / 0.72) * 100;
    const end = Math.pow(Math.min(1, (index + 1) / (spectrumColors.length - 1)), 1 / 0.72) * 100;
    return `rgb(${color.join(',')}) ${start}% ${end}%`;
  }).join(', ') + ')';

  function plotSpectrum(canvas, spectrum, channel, frequencyZoom) {
    const context = canvas.getContext('2d');
    const { frameCount, binCount } = spectrum;
    const visibleBinCount = visibleBins(spectrum, frequencyZoom);
    const image = context.createImageData(frameCount, visibleBinCount);
    const values = spectrum.channels[channel];
    let peakMagnitude = 0;
    for (let frame = 0; frame < frameCount; frame++) {
      for (let bin = 0; bin < binCount; bin++) {
        peakMagnitude = Math.max(peakMagnitude,
          binMagnitude(values, 2 * (frame * binCount + bin), bin, spectrum));
      }
    }
    const reference = Math.max(peakMagnitude, Number.EPSILON);
    for (let frame = 0; frame < frameCount; frame++) {
      for (let bin = 0; bin < visibleBinCount; bin++) {
        const magnitude = binMagnitude(values, 2 * (frame * binCount + bin), bin, spectrum);
        const relativeDb = magnitude > 0 ? 20 * Math.log10(magnitude / reference) : -100;
        const normalizedLevel = Math.min(1, Math.max(0, (relativeDb + 84) / 84));
        const level = Math.pow(normalizedLevel, 0.72);
        const color = spectrumColors[Math.floor(level * (spectrumColors.length - 1))];
        const pixel = 4 * ((visibleBinCount - 1 - bin) * frameCount + frame);
        image.data.set(color, pixel);
        image.data[pixel + 3] = 255;
      }
    }
    context.putImageData(image, 0, 0);
  }

  function plotOverview(canvas, spectrum) {
    const context = canvas.getContext('2d');
    const { frameCount, binCount } = spectrum;
    context.clearRect(0, 0, canvas.width, canvas.height);
    context.fillStyle = '#8bb6f2';
    for (let frame = 0; frame < frameCount; frame++) {
      let peak = 0;
      for (const values of spectrum.channels) {
        for (let bin = 0; bin < binCount; bin++) {
          peak = Math.max(peak, binMagnitude(values, 2 * (frame * binCount + bin), bin, spectrum));
        }
      }
      const height = Math.min(1, peak * 16) * canvas.height;
      context.fillRect(frame, (canvas.height - height) / 2, 1, height);
    }
  }

  function Waveform({ spectrum, channel, overlay = false }) {
    const waveform = (overlay ? spectrum?.channelWaveforms?.[channel] : spectrum?.waveform) ?? [];
    const xPosition = (index) => {
      if (!overlay || !spectrum) return index * 100 / Math.max(1, waveform.length - 1);
      const firstCenter = spectrum.firstFrameStart + spectrum.fftSize / 2;
      const span = Math.max(1, (spectrum.frameCount - 1) * spectrum.hopSize);
      return ((index + 0.5) * spectrum.sourceFrameCount / waveform.length - firstCenter) * 100 / span;
    };
    const upper = waveform.map((peak, index) => {
      const x = xPosition(index);
      return `${x},${50 - Math.min(1, peak) * 42}`;
    }).join(' ');
    const lower = waveform.slice().reverse().map((peak, index) => {
      const x = xPosition(waveform.length - 1 - index);
      return `${x},${50 + Math.min(1, peak) * 42}`;
    }).join(' ');
    return h('svg', {
      className: overlay ? 'waveform channel-waveform' : 'waveform', viewBox: '0 0 100 100', preserveAspectRatio: 'none',
      'aria-label': overlay ? 'Forma de onda del canal ' + (channel + 1) : 'Forma de onda del audio nativo', role: 'img',
    }, h('line', { x1: 0, y1: 50, x2: 100, y2: 50, className: 'waveform-midline' }),
      h('polygon', { points: upper + ' ' + lower, className: 'waveform-fill' }));
  }

  function Plot({ spectrum, channel, className, frequencyZoom = 1 }) {
    const canvas = useRef(null);
    useEffect(() => {
      if (!canvas.current || !spectrum) return;
      if (channel < 0) plotOverview(canvas.current, spectrum);
      else plotSpectrum(canvas.current, spectrum, channel, frequencyZoom);
    }, [channel, frequencyZoom, spectrum]);
    const height = channel < 0 ? 44 : (spectrum ? visibleBins(spectrum, frequencyZoom) : 1);
    return h('canvas', {
      key: spectrum ? 'data' : 'empty',
      ref: canvas, className, width: spectrum?.frameCount ?? 1,
      height, 'aria-hidden': true,
    });
  }

  function Editor({ analysis, snapshot, busy, sendCommand }) {
    const [frequencyZoom, setFrequencyZoom] = useState(1);
    const [showWaveform, setShowWaveform] = useState(true);
    const spectrum = analysis?.spectrum;
    const start = spectrum ? (spectrum.firstFrameStart + spectrum.fftSize / 2) / spectrum.sampleRate : 0;
    const end = spectrum ? start + (spectrum.frameCount - 1) * spectrum.hopSize / spectrum.sampleRate : 0;
    const topHz = spectrum ? (visibleBins(spectrum, frequencyZoom) - 1) * spectrum.sampleRate / spectrum.fftSize : 0;
    const frequencyLabel = (hz) => (hz / 1000).toFixed(2);
    const channels = spectrum ? spectrum.channels.map((_, channel) => channel) : [0, 1];
    const editor = useRef(null);
    useEffect(() => {
      // React delegates wheel events passively. Cancel native scrolling explicitly.
      const plots = editor.current?.querySelectorAll('.channel-canvas') ?? [];
      const cancelScroll = (event) => { if (wheelPixels(event)) event.preventDefault(); };
      plots.forEach((plot) => plot.addEventListener('wheel', cancelScroll, { passive: false }));
      return () => plots.forEach((plot) => plot.removeEventListener('wheel', cancelScroll));
    }, [spectrum]);
    function zoomBy(steps) {
      setFrequencyZoom((value) => clamp(value * Math.pow(1.12, clamp(steps, -100, 100)), 1, 8));
    }
    function handleWheel(event) {
      const pixels = wheelPixels(event);
      if (!pixels) return;
      if (!event.defaultPrevented) event.preventDefault();
      zoomBy(-pixels / 100);
    }
    function handleKey(event) {
      if (event.ctrlKey || event.metaKey || event.altKey) return;
      if (!['+', '=', '-', '0'].includes(event.key)) return;
      event.preventDefault();
      if (event.key === '0') setFrequencyZoom(1);
      else zoomBy(event.key === '-' ? -1 : 1);
    }
    return h('main', { id: 'workspace', ref: editor, tabIndex: -1, className: 'editor-area', 'aria-label': 'Editor de Restauración' },
      h('div', { className: 'editor-caption' }, h('h1', null, 'Restauración'),
        h('button', { disabled: busy, onClick: () => sendCommand('importAudio') }, busy ? 'Cargando…' : 'Abrir audio…'),
        h('span', { className: 'audio-file-summary' }, snapshot?.fileName || 'Demostración sintética',
          snapshot && ' · ' + snapshot.fileFormat + ' · ' + snapshot.sampleRate + ' Hz · ' + snapshot.channelCount + ' canales'),
        h('span', { className: 'audio-import-limit' }, 'Primeros ' + (snapshot?.importLimitSeconds ?? 60) + ' s como máximo',
          snapshot && ' · cargados ' + clock(snapshot.durationSeconds) + ' de ' + clock(snapshot.sourceDurationSeconds)),
        h('span', { role: analysis?.error ? 'alert' : 'status' }, analysis?.error ||
          (spectrum ? 'STFT nativa · Color: −84 a 0 dB respecto al pico de cada canal' : 'Cargando frames STFT…')),
        h('span', { className: 'zoom-readout', role: 'status' }, 'Zoom freq ' + frequencyZoom.toFixed(2) + '× · 0–' + frequencyLabel(topHz) + ' kHz')),
      h(Waveform, { spectrum }),
      h(Plot, { spectrum, channel: -1, className: 'overview' }),
      h('div', { className: 'channels' }, ...channels.map((channel) =>
        h('div', { key: channel, className: 'channel' },
          h('div', { className: 'db-axis', 'aria-hidden': true },
            h('strong', { className: 'channel-name' }, channel === 0 ? 'L' : channel === 1 ? 'R' : String(channel + 1)),
            h('span', null, 'STFT')),
          h('div', { className: 'channel-canvas', tabIndex: 0, role: 'group', onWheel: handleWheel, onKeyDown: handleKey,
            'aria-label': 'Espectrograma de canal ' + (channel === 0 ? 'izquierdo' : 'derecho') +
              ', frecuencia 0 a ' + frequencyLabel(topHz) + ' kHz; rueda o teclas + y − para zoom, 0 para restablecer' },
            h(Plot, { spectrum, channel, className: 'channel-plot', frequencyZoom }),
            showWaveform && spectrum?.channelWaveforms?.[channel] && h(Waveform, { spectrum, channel, overlay: true }),
            h('div', { className: 'selection-overlay', hidden: true, 'aria-hidden': true })),
          h('div', { className: 'frequency', 'aria-hidden': true },
            h('span', null, frequencyLabel(topHz) + ' kHz'), h('span', null, frequencyLabel(topHz / 2)), h('span', null, '0')),
          h('div', { className: 'rx-color-scale', style: { background: spectrumGradient }, 'aria-hidden': true })))),
      h('div', { className: 'rx-tool-strip', role: 'group', 'aria-label': 'Zoom de frecuencia' },
        h('button', { type: 'button', 'aria-label': 'Reducir frecuencia', disabled: frequencyZoom <= 1,
          onClick: () => zoomBy(-1) }, '−'),
        h('button', { type: 'button', 'aria-label': 'Ampliar frecuencia', disabled: frequencyZoom >= 8,
          onClick: () => zoomBy(1) }, '+'),
        h('button', { type: 'button', 'aria-label': 'Restablecer zoom', onClick: () => setFrequencyZoom(1) }, '1:1'),
        h('button', { 'aria-label': 'Mostrar forma de onda', 'aria-pressed': showWaveform, onClick: () => setShowWaveform((value) => !value) }, 'Forma de onda'),
        h('span', null, 'Rueda / + / − · 0 restablece · Solo visualización')),
      h('div', { className: 'ruler', 'aria-hidden': true }, h('span', null, clock(start)),
        h('span', null, clock(start + (end - start) * 0.25)),
        h('span', null, clock((start + end) / 2)),
        h('span', null, clock(start + (end - start) * 0.75)),
        h('span', null, clock(end))));
  }

  function Inspector({ snapshot, sendCommand, busy, searchRef }) {
    const [query, setQuery] = useState('');
    const [cutoffHz, setCutoff] = useState('2000');
    const [fftSize, setFFTSize] = useState(1024);
    const [overlap, setOverlap] = useState(4);
    const search = query.trim().toLocaleLowerCase();
    const showFilter = 'reparación paso bajo espectral low-pass fft'.includes(search);
    const steps = snapshot?.steps ?? [];
    const pending = snapshot?.pending;

    function submit(event) {
      event.preventDefault();
      sendCommand('previewLowPass', { cutoffHz: Number(cutoffHz), fftSize, overlap });
    }

    return h('aside', { className: 'inspector', 'aria-label': 'Módulos e historial' },
      h('section', { className: 'module-browser', 'aria-labelledby': 'modules-title' },
        h('h2', { id: 'modules-title' }, 'Módulos'),
        h('label', { className: 'search' }, h('span', null, 'Buscar módulos'),
          h('input', { type: 'search', ref: searchRef, value: query, onChange: (event) => setQuery(event.target.value) })),
        showFilter
          ? h('section', { className: 'module module-card', 'aria-label': 'Reparación' },
            h('div', { className: 'module-category' }, 'Reparación'),
            h('form', { onSubmit: submit },
              h('div', { className: 'module-card-header' },
                h('h4', null, 'Paso bajo espectral')),
              h('fieldset', { disabled: busy || !snapshot },
                h('label', null, 'Corte (Hz)', h('input', {
                  type: 'number', required: true, min: 0, step: 'any',
                  value: cutoffHz, onChange: (event) => setCutoff(event.target.value),
                })),
                h('label', null, 'Tamaño FFT', h('select', {
                  value: fftSize, onChange: (event) => setFFTSize(Number(event.target.value)),
                }, ...fftSizes.map((size) => h('option', { key: size, value: size }, size)))),
                h('label', null, 'Solapamiento', h('select', {
                  value: overlap, onChange: (event) => setOverlap(Number(event.target.value)),
                }, ...[4, 8, 16].map((factor) => h('option', { key: factor, value: factor }, factor + '×')))),
                h('button', { type: 'submit', className: 'primary' }, 'Previsualizar'))))
          : h('p', { className: 'empty' }, 'No hay módulos que coincidan.')),
      h('section', { className: 'history', 'aria-labelledby': 'history-title' },
        h('div', { className: 'history-heading' }, h('h2', { id: 'history-title' }, 'Historial'),
          h('button', { disabled: busy || !snapshot?.canUndo, onClick: () => sendCommand('undo') }, 'Deshacer'),
          h('button', { disabled: busy || !snapshot?.canRedo, onClick: () => sendCommand('redo') }, 'Rehacer')),
        h('ol', null,
          h('li', { 'aria-current': !steps.length && !pending ? 'step' : undefined }, 'Original'),
          ...steps.map((step, index) => h('li', { key: index, 'aria-current': index === steps.length - 1 && !pending ? 'step' : undefined },
            'Paso bajo · ' + stepTitle(step))),
          pending && h('li', { 'aria-current': 'step' }, 'Pendiente · ' + stepTitle(pending))),
        h('div', { className: 'history-actions' },
          h('button', { disabled: busy || !pending, onClick: () => sendCommand('approve') }, 'Aprobar'),
          h('button', { disabled: busy || !pending, onClick: () => sendCommand('discard') }, 'Descartar'))));
  }

  function Transport({ snapshot, busy, sendCommand }) {
    const duration = snapshot?.durationSeconds ?? 0;
    return h('footer', { className: 'transport', 'aria-label': 'Transporte' },
      h('div', { className: 'rx-bottom' },
        h('section', { className: 'rx-transport', 'aria-label': 'Transporte' },
          h('div', { className: 'rx-transport-line' },
            h('time', null, clock(snapshot?.positionSeconds)),
            h('small', null, snapshot ? (snapshot.sampleRate + ' Hz · ' + snapshot.channelCount + ' ch') : '')), 
          h('div', { className: 'rx-transport-buttons' },
            h('button', { 'aria-label': 'Detener', disabled: busy || !snapshot, onClick: () => sendCommand('stop') }, '■'),
            h('button', { 'aria-label': snapshot?.isPlaying ? 'Detener' : 'Reproducir', disabled: busy || !snapshot, onClick: () => sendCommand(snapshot.isPlaying ? 'stop' : 'play') },
              snapshot?.isPlaying ? '❚❚' : '▶'),
            h('button', { disabled: true }, '↶'), h('button', { disabled: true }, '↷')),
          h('div', { role: 'group', 'aria-label': 'Fuente de escucha', className: 'listen' },
            ...[['original', 'Original'], ['processed', 'Procesado']].map(([source, label]) =>
              h('button', { key: source, disabled: busy || !snapshot, 'aria-pressed': snapshot?.source === source,
                onClick: () => sendCommand('setSource', { source }) }, label)))),
        h('section', { className: 'rx-meters', 'aria-label': 'Medidores de nivel' },
          h('div', null, 'OUTPUT'),
          ...['L', 'R'].map((channel) => h('div', { key: channel },
            h('span', null, channel), h('meter', { min: 0, max: 1, value: snapshot ? .68 : 0, 'aria-label': 'Nivel ' + channel }),
            h('small', null, snapshot ? '−3.2 dB' : '−∞'))),
          h('small', null, 'PEAK · RMS')),
        h('section', { className: 'rx-selection-row', 'aria-label': 'Selección' },
          h('div', { className: 'rx-selection-table' },
            h('span', null, 'SEL'), h('span', null, 'START'), h('span', null, 'END'), h('span', null, 'LENGTH'),
            h('span', null, 'dB'), h('span', null, 'Hz'), h('span', null, 'FFT'), h('span', null, 'OVR')),
          h('div', { className: 'rx-selection-inputs' },
            h('label', null, 'From', h('input', { readOnly: true, value: clock(snapshot?.positionSeconds) })),
            h('label', null, 'To', h('input', { readOnly: true, value: clock(duration) })),
            h('label', null, 'Length', h('input', { readOnly: true, value: clock(duration) })))),
      ));
  }

  function App() {
    const [snapshot, setSnapshot] = useState(null);
    const [busy, setBusy] = useState(false);
    const [analysis, setAnalysis] = useState(null);
    const spectrumRevision = snapshot?.spectrumRevision;
    const [transportError, setTransportError] = useState('');
    const searchRef = useRef(null);
    const actionInFlight = useRef(false);
    const requestID = useRef(0);

    async function sendCommand(action, parameters, silent = false) {
      if (actionInFlight.current) return;
      if (!silent) {
        actionInFlight.current = true;
        setBusy(true);
        setTransportError('');
      }
      const id = ++requestID.current;
      try {
        const response = await send(action, parameters);
        if (id === requestID.current) setSnapshot(response);
      } catch (error) {
        if (id === requestID.current && !silent) setTransportError(error.message);
      } finally {
        if (!silent) {
          actionInFlight.current = false;
          setBusy(false);
        }
      }
    }

    useEffect(() => { sendCommand('state'); }, []);
    useEffect(() => {
      if (spectrumRevision == null) return undefined;
      let active = true;
      send('spectrum').then((response) => {
        if (!active || response.spectrumRevision !== spectrumRevision) return;
        if (response.spectrumError) throw new Error(response.spectrumError);
        setAnalysis({ revision: spectrumRevision, spectrum: decodeRestorationSpectrum(response.spectrum) });
      }).catch((error) => {
        if (active) setAnalysis({ revision: spectrumRevision, error: error.message });
      });
      return () => { active = false; };
    }, [spectrumRevision]);
    useEffect(() => {
      if (!snapshot?.isPlaying) return undefined;
      const timer = setInterval(() => sendCommand('state', undefined, true), 120);
      return () => clearInterval(timer);
    }, [snapshot?.isPlaying]);

    const failure = snapshot?.error;
    const message = transportError || (failure && (failure.message +
      (failure.engineCode == null ? '' : ' (código ' + failure.engineCode + ')')));
    return h(React.Fragment, null,
      h('header', { className: 'topbar' }, h('strong', null, 'Cross Music Editor'),
        h('span', { className: 'file-title' }, 'Tonos estéreo'), h('span', { className: 'demo' }, 'Demostración sintética')),
      h('nav', { className: 'workspace-tabs', 'aria-label': 'Espacios de trabajo' },
        h('button', { disabled: busy || !handler, onClick: () => sendCommand('openSourceCheck') }, 'Source Check'),
        h('span', { 'aria-current': 'page' }, 'Restoration')),
      h('div', { className: 'studio' },
        h('nav', { className: 'activity-bar', 'aria-label': 'Barra de actividades' },
          h('a', { href: '#workspace', 'aria-label': 'Editor de Restauración', 'aria-current': 'page' }, '≋'),
          h('button', { 'aria-label': 'Buscar módulos', onClick: () => searchRef.current?.focus() }, '⌕')),
        h(Editor, { analysis: analysis?.revision === spectrumRevision ? analysis : null, snapshot, busy, sendCommand }),
        h(Inspector, { snapshot, sendCommand, busy, searchRef })),
      message && h('div', { className: 'failure', role: 'alert' }, message),
      h(Transport, { snapshot, busy, sendCommand }));
  }

  ReactDOM.createRoot(document.getElementById('root')).render(h(App));
})();
