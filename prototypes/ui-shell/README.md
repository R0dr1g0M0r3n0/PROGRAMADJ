# Cross Music Editor — local browser prototype

Source Check is an isolated React 18 component inside the existing classic-script shell; the other editor stages remain unchanged. React and ReactDOM are pinned local dependencies, loaded from this prototype's `node_modules` so the browser makes no runtime network requests. This keeps React state-driven interactions (`useState`) limited to the screen that needs them instead of introducing a full-app migration or bundler.

Install the pinned local packages once (with a populated npm cache this can run offline):

```sh
npm ci --offline --prefix prototypes/ui-shell
```

Serve the repository over localhost and open `http://localhost:8000/prototypes/ui-shell/` (for example, run `python3 -m http.server 8000` from the repository root). This avoids browser restrictions on `file:` URLs. The mockup itself remains offline after dependency installation. Use the workspace links to explore the five editing steps. Browser Back and Forward return to the previous workspace.

- **DJ Preparation:** Select a hot cue or use the Seek slider. Play moves the demo playhead silently; Grid, Loop, and zoom affect the visual timeline.
- **Library:** Search or filter the synthetic collection, select a track, then open it in DJ Preparation.
- **Restoration:** Switch between the two synthetic traces and mark events reviewed.
- **Warp:** Select an arrangement clip, choose a numbered anchor in Clip Detail or the Inspector, and nudge it with the tick buttons.
- **Sample Repair:** Draw across the sample points, or use Tab to reach Sample index and Amplitude and adjust them with the arrow keys. Undo reverses one pencil stroke or keyboard amplitude edit. Reset restores the original points and can also be undone.
- **Analysis:** Switch between fixed reference and candidate measurements.

**Source Check:** Inspect a synthetic Spek-inspired time/frequency spectrogram and illustrative codec facts. Possible lossy provenance is presented as indeterminate: the current PCM/WAV codec cannot establish whether the material was previously transcoded. The bottom player only animates a local timeline; it never outputs audio.

This is a design review surface, not an audio editor. All waveform shapes, clips, spectrogram cells, sample values, and measurements are synthetic; nothing is played, processed, imported, exported, or stored. Refresh clears session edits.

Run the local behavioral tests from the repository root:

```sh
node --test prototypes/ui-shell/*.test.mjs
```

### RX 11 empty-session measurement observations

The RX 11 empty editor was inspected without opening audio. The Markers and Regions window showed an empty table (Name, Start, End, Length, Comment), a Search field, and disabled Add, Remove selected, Export Marker File, and Import Marker File controls. The Spectrum Analyzer showed zero Start/End times and an empty frequency/magnitude grid. Waveform Statistics showed empty Mono readings and “Make a selection to compute statistics.” These three prototype windows are illustrative only; their controls do not analyze or access files. The common prototype's simulated render action is not an RX measurement operation.

Evidence boundaries: REA observed the empty main window (`ev_8118666e7ac57ca88e06b2c29c542701eb3208bb3d47e34072a17a7989eb2a9d`); native accessibility and screenshots showed the three floating windows. REA's direct floating-window capture returned `capability_unavailable` for Waveform Statistics, so those screenshots were inspected through native UI instead. In a subsequent empty-session capture, Modules > Plug-in > Apple > AUFilter opened the Plug-in window: the selector showed AUFilter, a graph titled “Filtro”, and a loaded status; Preview, Bypass, Compare and Render were disabled. The mockup is an illustrative example of that installed plug-in, not a default or a functional plug-in host. The Edit menu showed Find Similar Event and its navigation commands disabled in the empty session. With a generated four-second WAV selected in full, Find Similar Event opened a floating window: Similarity showed 0,5; Find previous, Find next and Find all were enabled, while Add Markers was disabled. The prototype disables all controls and is illustrative; no search was run, and the observed value is not established as a default. Alternate plug-ins, measurement settings and populated/audio-dependent states were not inspected.
