# Restoration React/WKWebView demo

## Handoff

One writer in Codex Cloud. The immutable Git base is `13aa4ed049fe75da24918d5f24b637482d0d7d46`. The baseline worktree also contains the previous visual slice in `App/AudioForgeApp.swift`, `App/RestorationWorkspaceView.swift`, and `Tests/Restoration/test_workspace_wiring.py`. Preserve those edits. The browser design input is `40c989b3006f1857bb9380a4d67f07716eb969a1:prototypes/ui-shell`. Use its shell structure, local React 18.3.1 dependency pin, and studio layout as references. Product-specific examples in the recovered prototype are outside this slice.

The parent orchestrator owns the Engram mirror at `odd/restoration-react-wkwebview/tasks`. Cloud owns this repository record. The requested frontend-developer, accessibility-inclusive-design, ux-usability-foundations, and ui-skills files under `/Users/rodrigo` are unavailable here. Apply repository conventions.

## Authorized write set

- `odd/tasks/restoration-react-wkwebview.md` for scope and evidence.
- `App/AudioForgeApp.swift` for the Restoration host switch only. Preserve the existing native view as the earlier visual slice.
- `App/RestorationWorkspaceView.swift` for the shared workspace fallback and RX-style embedded editor surface.
- `App/RestorationWebHost.swift` for WebKit containment and the message handler with replies.
- `App/RestorationWebSession.swift` for Codable messages, demo audio generation and native state projection.
- `App/RestorationWeb/index.html`, `App/RestorationWeb/studio.css`, `App/RestorationWeb/restoration.js`, and `App/RestorationWeb/bridge.js` for the local React screen.
- `App/RestorationWeb/react.production.min.js`, `App/RestorationWeb/react-dom.production.min.js`, and `App/RestorationWeb/REACT-LICENSE.txt` for the locally bundled, pinned runtime.
- `CMakeLists.txt` for app assets, WebKit, and the existing native test target.
- `Tests/Restoration/restoration_test.swift` for new Swift demo/bridge tests only.
- `Tests/Restoration/restoration_web.test.cjs` for transport and resource/wiring tests.
- `Tests/Restoration/test_workspace_wiring.py` for the existing shell route assertion only.

## Acceptance

1. The app opens the Restoration route in a locally bundled, main-frame-only WKWebView with restricted navigation and a versioned request/reply interface. The page policy blocks network, embeds, and media. The shell renders the browser mockup’s header, workspace tabs, activity rail, overview, dual-channel plot, Modules/History inspector and transport/status. The synthetic plot is labeled and display-only.
2. Swift generates the in-memory stereo demo. Web actions preview the typed low-pass parameters through the existing Bridge/DSP, approve or discard the native pending operation, undo or redo in native history, and use native Original/Processed A/B playback. Native replies carry transport values, history steps and errors. JavaScript does not synthesize history or audio.
3. Test malformed and unsupported commands, request serialization, preservation of Original and bit-identical replay, and local resource and shell wiring. Record observable RED before implementation, GREEN and a minimal refactor, then re-run the checks. Independent macOS acceptance must remain visible if unavailable.

Only the listed files may be edited. Use bounded local test commands with at most four build jobs and two minutes per check. Temporary dependency/build outputs belong outside the checkout or under ignored paths. No app network, user audio, file import in this demo, de-hum, de-click, streaming, third-party editor copying, commit, push or PR.

## Implementation and evidence

The app routes Restoration to the local React bundle. The earlier native view and its synthetic plot edits remain in the worktree. The WebKit host permits the bundled index in the main frame, limits file reads to the bundle subdirectory, uses a non-persistent store, and tears down its handler and native audition on exit. The JavaScript bridge has a finite set of version-1 commands and receives serialized native snapshots. Swift creates two seconds of stereo tones. Preview, approval, discard, undo, redo and A/B use the existing Engine processor, history and preview controller. The drawn overview and spectrogram are independent synthetic illustrations. The demo has no file import command.

### RED, GREEN and REFACTOR

- RED: `node --test Tests/Restoration/restoration_web.test.cjs` exited 1, 0/3 passed. The bridge module and local entry file were missing. The Swift bridge/replay cases were written in the same test-first step.
- GREEN: the same Node command passed 3/3, and the updated workspace-wiring suite passed 5/5 after the seam, native routing and bundle became available.
- REFACTOR: separated native state projection from dispatch and gave the inspector fields a bounded width. The first Chromium viewport run reproduced horizontal overflow at 820 px. The width change cleared it at 390, 820 and 1100 px. Node and Python checks passed again.
- Chromium: `timeout 120s python3 /tmp/programadj-restoration-web-smoke.py` exited 0. The temporary Playwright harness served the checked-in assets through intercepted loopback requests under offline mode, with no server or external requests. It checked keyboard focus, search, rendered canvases, the exact low-pass payload, pending/discard/approve/replay, A/B, play/stop and Source Check events. Its injected reply recorder verifies browser wiring. macOS must verify the real WKWebView messaging and Swift/DSP effects. The first direct `file:` attempt encountered Chromium's administrator policy.
- The exact React and ReactDOM 18.3.1 UMD production files were obtained from the recovered npm lockfile. The first install failed because the default npm cache was outside the writable roots. A fresh `mktemp -d` directory populated with that lockfile and manifest succeeded with `timeout 100s npm ci --prefix "$deps" --cache "$deps/cache" --ignore-scripts --no-audit --no-fund --fetch-retries=0 --registry=https://registry.npmjs.org`. The two license files matched. This was development dependency retrieval. The app bundle is self-contained.

### Commands and results

The following commands exited 0 from the repository root, except the native configure probe listed separately.

```sh
node --check App/RestorationWeb/bridge.js
node --check App/RestorationWeb/restoration.js
node --test Tests/Restoration/restoration_web.test.cjs
python3 -B -m unittest discover -s Tests/Restoration -p 'test_workspace_wiring.py'
timeout 120s c++ -std=c++20 -Wall -Wextra -Wpedantic -Wconversion -Werror -IAPI -IEngine/include Tests/DSP/spectral_low_pass_test.cpp -o /tmp/programadj-restoration-web-low-pass
timeout 120s /tmp/programadj-restoration-web-low-pass
timeout 120s c++ -std=c++20 -O2 -Wall -Wextra -Wpedantic -Wconversion -Werror -fsanitize=undefined -fno-sanitize-recover=all -IAPI -IEngine/include Tests/DSP/spectral_low_pass_test.cpp -o /tmp/programadj-restoration-web-low-pass-ubsan
timeout 120s /tmp/programadj-restoration-web-low-pass-ubsan
timeout 120s c++ -std=c++20 -IAPI Engine/src/engine.cpp Tests/DSP/gain_quality_safety_test.cpp -o /tmp/programadj-restoration-web-gain
timeout 120s /tmp/programadj-restoration-web-gain
timeout 120s build/cloud-linux/venv/bin/cmake --build build/cloud-linux/Debug --parallel 4
timeout 120s build/cloud-linux/venv/bin/ctest --test-dir build/cloud-linux/Debug -C Debug --no-tests=error --output-on-failure
git diff --check
```

The spectral mask passed in both builds. Gain DSP passed. The Cloud portable CTest suite passed 3/3. `timeout 120s build/cloud-linux/venv/bin/cmake -S . -B /tmp/programadj-restoration-web-xcode -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64` exited 1 with `Could not create named generator Xcode`. Neither `swiftc` nor `xcodebuild` was available.

### macOS and review boundary

Use a separate macOS build directory for native acceptance. Inspect the generated app for `Contents/Resources/RestorationWeb/index.html` and its six sibling resource files, then open Restoration and exercise Preview, Approve, Undo, Redo and A/B on the two-second demo. Review the candidate against the immutable commit and the previous dirty-worktree boundary above. Independent acceptance remains pending.

```sh
cmake -S . -B build/restoration-web -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64
cmake --build build/restoration-web --config Debug --parallel 4 --target AudioForge AudioForgeRestorationTests
ctest --test-dir build/restoration-web -C Debug --no-tests=error --output-on-failure -R '^AudioForgeRestorationTests$'
```

## Corrección de Spec con frames STFT nativos

Esta corrección sustituye el criterio anterior de espectrograma ilustrativo. El audio sigue siendo una demo sintética, y la gráfica debe salir de los buffers complejos que entrega el callback del motor STFT existente. Un solo escritor. Alcance de edición: este registro, `App/RestorationWebSession.swift`, `App/RestorationWeb/bridge.js`, `App/RestorationWeb/restoration.js`, `App/RestorationWeb/studio.css` (solo escala de píxeles), `Tests/Restoration/restoration_web.test.cjs` y `Tests/Restoration/restoration_test.swift`. Sin cambios al motor ni a la lógica de DSP, historial, Original, reproducción o undo/redo. Sin red, música del usuario, commit ni push.

Aceptación: enviar todos los frames y bins complejos de cada canal con formato y geometría explícitos. Mostrar la fuente A/B seleccionada, invalidar la gráfica cuando cambia su audio y mantener el transporte periódico liviano. El canvas aplica escala de magnitud y color a las muestras del motor. El resumen también deriva de esos datos. Rechazar un paquete malformado. Registrar RED observable, GREEN y los límites de verificación en Linux.

### Evidencia de la corrección

- RED: `node --test Tests/Restoration/restoration_web.test.cjs` salió 1, 3/4 pasaron. El transporte rechazó `spectrum` como comando desconocido. Se agregó en el mismo paso la prueba Swift que compara cada componente serializado con el callback de referencia, revisa las dimensiones y comprueba el cambio de fuente.
- GREEN: el mismo comando salió 0, 4/4 pasaron. El comando `spectrum` usa `RestorationEngineProcessor.processSTFT` en modo de observación sobre Original o el audio Procesado vigente. La ventana de visualización usa FFT 1024, salto 256 y todos los frames incluidos los bordes acolchados. Se envían el inicio del primer frame y una trama Float32 little-endian por canal, ordenada por frame, bin, real e imaginario. El color muestra magnitud y el resumen usa el pico espectral. Los mensajes periódicos solo llevan la revisión, sin los bytes del espectro.
- Escala y validación: se conserva un píxel lógico por frame y bin, se evita la interpolación del canvas escalado y se rechazan dimensiones, longitudes y valores no finitos. Los dos tests de sintaxis JS, Node 4/4, comprobaciones Python 5/5 y `git diff --check` salieron 0.
- `timeout 120s python3 /tmp/programadj-restoration-native-frames-smoke.py` salió 0. Chromium sin conexión con mensajes de prueba verificó píxeles exactos de un bin imaginario, separación de canales y redibujado al previsualizar, descartar y volver a Original. El navegador usó paquetes de prueba locales. El motor real y el transporte WKWebView requieren macOS para esa verificación.
- El test de máscara espectral y los tres CTest portables (Engine, DJLibrary y ProjectPersistence) pasaron. La comprobación del diff confirmó que la API STFT, el motor, el procesador Swift, el historial y el controlador A/B conservan su contenido de HEAD.

```sh
node --check App/RestorationWeb/bridge.js
node --check App/RestorationWeb/restoration.js
node --test Tests/Restoration/restoration_web.test.cjs
python3 -B -m unittest discover -s Tests/Restoration -p test_workspace_wiring.py
timeout 120s c++ -std=c++20 -Wall -Wextra -Wpedantic -Wconversion -Werror -IAPI -IEngine/include Tests/DSP/spectral_low_pass_test.cpp -o /tmp/programadj-spec-low-pass
timeout 120s /tmp/programadj-spec-low-pass
timeout 120s build/cloud-linux/venv/bin/ctest --test-dir build/cloud-linux/Debug -C Debug --no-tests=error --output-on-failure
git diff --check
```

`timeout 120s build/cloud-linux/venv/bin/cmake -S . -B /tmp/programadj-spec-xcode -G Xcode -DCMAKE_OSX_ARCHITECTURES=arm64` salió 1 con `Could not create named generator Xcode`. No hay `swiftc` ni `xcodebuild` en esta instancia, por lo que la prueba nueva de equivalencia bit a bit y la app WKWebView siguen pendientes de ejecución nativa.

### Local transfer and native verification

The first seven-file Cloud export omitted the host, HTML, React runtime/license assets and CMake wiring. The missing artifacts were recreated locally from the authorized slice: the React 18.3.1 UMD files came from the existing offline npm cache, and the WKWebView host, local shell, resource list and WebKit link were restored in the checkout. The local Node resource test exposed the omission before the repair (3/4 passed, `index.html` missing).

The native restoration test then exposed that replaying STFT operations from `Original` was numerically equivalent but not bit-identical. `App/RestorationHistory.swift` now retains approved audio states and redo audio snapshots so undo/redo returns the exact previously approved samples without mutating `Original`. This is the only scope expansion beyond the initial Cloud authorized list and is required by the bit-identical acceptance criterion.

Observed local checks after repair:

```text
node --check App/RestorationWeb/bridge.js                 PASS
node --check App/RestorationWeb/restoration.js            PASS
node --test Tests/Restoration/restoration_web.test.cjs    PASS 4/4
python workspace wiring                                 PASS 3/3
cmake -S . -B build/restoration-web -G Xcode              PASS
cmake --build ... --target AudioForge AudioForgeRestorationTests PASS
ctest -R ^AudioForgeRestorationTests$                    PASS 1/1
resource bundle inspection                                PASS 7/7
git diff --check                                          PASS
```

No commit or push was made. The built app has not been launched for interactive macOS UI acceptance yet.

### Scope clarification from product review

Restoration must remain embedded in the same workspace surface as the existing React/Spec/Fakin' The Funk area. It must not open a second window or replace the shared shell with an unrelated route. The native workspace fallback is therefore also an authorized visual target until the WebKit route is proven live.
