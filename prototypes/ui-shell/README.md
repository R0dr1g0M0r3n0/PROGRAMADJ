# Cross Music Editor — local browser prototype

Open `prototypes/ui-shell/index.html` directly in a modern browser. On macOS, from the repository root:

```sh
open prototypes/ui-shell/index.html
```

No build, server, network, accounts, or dependencies are needed. Use the workspace links to explore Library, DJ Preparation, Restoration, Warp, Sample Repair, and Analysis. Browser Back and Forward return to the previous workspace.

- **DJ Preparation:** Select a hot cue or use the Seek slider. Play moves the demo playhead silently; Grid, Loop, and zoom affect the visual timeline.
- **Library:** Search or filter the synthetic collection, select a track, then open it in DJ Preparation.
- **Restoration:** Switch between the two synthetic traces and mark events reviewed.
- **Warp:** Select an arrangement clip, choose a numbered anchor in Clip Detail or the Inspector, and nudge it with the tick buttons.
- **Sample Repair:** Draw across the sample points, or use Tab to reach Sample index and Amplitude and adjust them with the arrow keys. Undo reverses one pencil stroke or keyboard amplitude edit. Reset restores the original points and can also be undone.
- **Analysis:** Switch between fixed reference and candidate measurements.

This is a design review surface, not an audio editor. All waveform shapes, clips, sample values, and measurements are synthetic; nothing is played, processed, imported, exported, or stored. Refresh clears session edits.

Run the local behavioral tests from the repository root:

```sh
node --test prototypes/ui-shell/*.test.mjs
```
