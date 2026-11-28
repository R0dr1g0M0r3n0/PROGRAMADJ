'use strict';

(function (root) {
  const plainActions = new Set(['state', 'spectrum', 'approve', 'discard', 'undo', 'redo', 'play', 'stop', 'openSourceCheck', 'importAudio']);
  const version = 1;

  function createRestorationBridge(postMessage) {
    return async function send(action, parameters = {}) {
      if (action === 'previewLowPass') {
        const { cutoffHz, fftSize, overlap } = parameters;
        if (!Number.isFinite(cutoffHz) || cutoffHz <= 0 || !Number.isInteger(fftSize) ||
            fftSize < 16 || fftSize > 16384 || (fftSize & (fftSize - 1)) !== 0 ||
            ![4, 8, 16].includes(overlap) || Object.keys(parameters).length !== 3) {
          throw new Error('Los parámetros del paso bajo no son válidos.');
        }
      } else if (action === 'setSource') {
        if (!['original', 'processed'].includes(parameters.source) || Object.keys(parameters).length !== 1) {
          throw new Error('Los parámetros de escucha no son válidos.');
        }
      } else {
        if (!plainActions.has(action)) throw new Error('Comando de Restauración desconocido.');
        if (Object.keys(parameters).length) throw new Error('El comando no acepta parámetros.');
      }

      if (typeof postMessage !== 'function') throw new Error('La sesión nativa no está disponible.');
      const reply = JSON.parse(await postMessage(JSON.stringify({ version, action, ...parameters })));
      if (reply?.version !== version) throw new Error('La versión del puente de Restauración no coincide.');
      return reply;
    };
  }

  function decodeRestorationSpectrum(payload) {
    const invalid = () => new Error('El paquete STFT no tiene la forma esperada.');
    if (!payload) throw invalid();
    const { sampleRate, fftSize, hopSize, sourceFrameCount, frameCount, firstFrameStart, waveform = [], channelWaveforms, channels } = payload;
    if (!Number.isFinite(sampleRate) || sampleRate <= 0 ||
        !Number.isInteger(fftSize) || fftSize < 16 || fftSize > 16384 || (fftSize & (fftSize - 1)) !== 0 ||
        !Number.isInteger(hopSize) || ![4, 8, 16].includes(fftSize / hopSize) ||
        !Number.isSafeInteger(sourceFrameCount) || sourceFrameCount <= 0 ||
        firstFrameStart !== hopSize - fftSize || frameCount !== Math.ceil((sourceFrameCount - firstFrameStart) / hopSize) ||
        !Array.isArray(waveform) || waveform.length < 1 || waveform.length > 4096 ||
        waveform.some((value) => !Number.isFinite(value) || value < 0) ||
        !Array.isArray(channels) || channels.length < 1 || channels.length > 32) throw invalid();
    if (channelWaveforms !== undefined && (!Array.isArray(channelWaveforms) ||
        channelWaveforms.length !== channels.length || channelWaveforms.some((envelope) =>
          !Array.isArray(envelope) || envelope.length !== waveform.length ||
          envelope.some((value) => !Number.isFinite(value) || value < 0)))) throw invalid();
    const binCount = fftSize / 2 + 1;
    const componentCount = frameCount * binCount * 2;
    const byteCount = componentCount * 4;
    const samples = channels.map((channel) => {
      if (typeof channel !== 'string' || channel.length !== Math.ceil(byteCount / 3) * 4) throw invalid();
      let bytes;
      try {
        bytes = Uint8Array.from(atob(channel), (character) => character.charCodeAt(0));
      } catch {
        throw invalid();
      }
      if (bytes.length !== byteCount) throw invalid();
      const view = new DataView(bytes.buffer);
      const values = new Float32Array(componentCount);
      for (let index = 0; index < componentCount; index++) {
        const value = view.getFloat32(index * 4, true);
        if (!Number.isFinite(value)) throw invalid();
        values[index] = value;
      }
      return values;
    });
    return { sampleRate, fftSize, hopSize, sourceFrameCount, frameCount, firstFrameStart, binCount, waveform, channelWaveforms, channels: samples };
  }

  if (typeof module === 'object' && module.exports) {
    module.exports = { createRestorationBridge, decodeRestorationSpectrum };
  } else {
    root.createRestorationBridge = createRestorationBridge;
    root.decodeRestorationSpectrum = decodeRestorationSpectrum;
  }
})(globalThis);
