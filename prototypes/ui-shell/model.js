/* Shared demo behavior. A classic script keeps file:// loading dependency-free. */
(() => {
  'use strict';

  const clamp = (value, min, max) => Math.min(max, Math.max(min, value));
  const seek = (time, duration) => clamp(time, 0, duration);

  function advance(time, elapsed, duration, loop) {
    const next = time + elapsed;
    if (loop && time < loop.end && next >= loop.end) {
      return loop.start + (next - loop.end) % (loop.end - loop.start);
    }
    return seek(next, duration);
  }

  function visibleWindow(duration, time, zoom) {
    const span = duration / zoom;
    const start = clamp(time - span / 2, 0, duration - span);
    return { start, end: start + span };
  }

  function filterTracks(tracks, query) {
    const terms = query.toLowerCase().trim().split(/\s+/);
    return tracks.filter(({ title, artist, key }) => {
      const fields = `${title} ${artist} ${key}`.toLowerCase();
      return terms.every((term) => fields.includes(term));
    });
  }

  const sampleValue = (value) => clamp(Math.round(value), -100, 100);
  function pointAt(x, y, length) {
    return {
      index: Math.round(clamp(x, 0, 1) * (length - 1)),
      value: sampleValue(100 - y * 200),
    };
  }

  function createEditor(initial) {
    const original = [...initial];
    const history = [];
    let values = [...original];
    let draft = null;
    let lastPoint = null;
    const differs = (before, after) => before.some((value, index) => value !== after[index]);
    const validPoint = (index, value) =>
      Number.isInteger(index) && index >= 0 && index < values.length && Number.isFinite(value);

    function set(index, value) {
      if (!validPoint(index, value)) return;
      const next = sampleValue(value);
      if (values[index] === next) return;
      if (!draft) history.push([...values]);
      values[index] = next;
    }

    return {
      get values() { return [...values]; },
      get canUndo() { return history.length > 0; },
      get changed() { return differs(values, original); },
      begin() { draft ??= [...values]; },
      set,
      strokeTo(index, value) {
        if (!draft || !validPoint(index, value)) return;
        const next = sampleValue(value);
        if (lastPoint) {
          const start = Math.min(lastPoint.index, index);
          const end = Math.max(lastPoint.index, index);
          for (let between = start + 1; between < end; between += 1) {
            const progress = (between - lastPoint.index) / (index - lastPoint.index);
            set(between, lastPoint.value + (next - lastPoint.value) * progress);
          }
        }
        set(index, next);
        lastPoint = { index, value: next };
      },
      commit() {
        if (draft && differs(draft, values)) history.push(draft);
        draft = null;
        lastPoint = null;
      },
      cancel() {
        if (draft) values = draft;
        draft = null;
        lastPoint = null;
      },
      undo() {
        if (!history.length) return false;
        values = history.pop();
        return true;
      },
      reset() {
        if (!differs(values, original)) return;
        history.push([...values]);
        values = [...original];
      },
    };
  }

  function offset(origin, current, delta, adjacent) {
    const next = origin + current + delta;
    const safe = delta > 0 ? Math.min(adjacent - 1, next) : Math.max(adjacent + 1, next);
    return safe - origin;
  }

  function gridPositions(points, offsets) {
    const anchors = points.map((point, i) => point + offsets[i]);
    return anchors.slice(0, -1).flatMap((start, i) =>
      Array.from({ length: 4 }, (_, beat) => start + (anchors[i + 1] - start) * beat / 4))
      .concat(anchors.at(-1));
  }

  function createGridEditor(points, offsets, duration) {
    let locked = false;
    let snapshot = [...offsets];
    let past = [];
    let future = [];
    const sync = () => {
      if (offsets.some((value, i) => value !== snapshot[i])) {
        past = [];
        future = [];
        snapshot = [...offsets];
      }
    };
    const restore = (values) => {
      offsets.splice(0, offsets.length, ...values);
      snapshot = [...offsets];
    };
    return {
      get locked() { return locked; },
      set locked(value) { locked = Boolean(value); },
      get canUndo() { sync(); return !locked && past.length > 0; },
      get canRedo() { sync(); return !locked && future.length > 0; },
      shift(milliseconds) {
        sync();
        if (locked || !Number.isFinite(milliseconds) || !milliseconds || !(duration > 0)) return false;
        const delta = milliseconds / 1000 / duration * 100;
        if (points.some((point, i) => point + offsets[i] + delta < 0 || point + offsets[i] + delta > 100)) return false;
        past.push([...offsets]);
        future = [];
        restore(offsets.map(value => value + delta));
        return true;
      },
      undo() {
        sync();
        if (locked || !past.length) return false;
        future.push([...offsets]);
        restore(past.pop());
        return true;
      },
      redo() {
        sync();
        if (locked || !future.length) return false;
        past.push([...offsets]);
        restore(future.pop());
        return true;
      },
    };
  }

  const phraseTypes = ['INTRO', 'VERSE2', 'VERSE6', 'BRIDGE', 'CHORUS', 'OUTRO'];
  function createPhraseEditor(duration, initial) {
    const segments = initial.map(({ start, type }) => ({ start, type }));
    let selected = 0;
    return {
      get segments() { return segments.map(segment => ({ ...segment })); },
      get selected() { return selected; },
      select(index) {
        if (!Number.isInteger(index) || index < 0 || index >= segments.length) return false;
        selected = index;
        return true;
      },
      cut() {
        const current = segments[selected];
        const end = segments[selected + 1]?.start ?? duration;
        const midpoint = (current.start + end) / 2;
        if (!(midpoint > current.start && midpoint < end)) return false;
        segments.splice(selected + 1, 0, { start: midpoint, type: current.type });
        selected += 1;
        return true;
      },
      setType(type) {
        if (!phraseTypes.includes(type)) return false;
        segments[selected].type = type;
        return true;
      },
      clear() {
        if (segments[selected].type === null) return false;
        segments[selected].type = null;
        return true;
      },
    };
  }

  globalThis.CrossMusicDemo = {
    transport: { seek, advance, visibleWindow },
    filterTracks,
    samples: { pointAt, createEditor },
    warp: { offset, gridPositions, createGridEditor },
    phrases: { types: phraseTypes, createEditor: createPhraseEditor },
  };
})();
