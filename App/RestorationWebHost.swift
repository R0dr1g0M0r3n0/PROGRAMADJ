import SwiftUI
import WebKit
import UniformTypeIdentifiers

struct RestorationWebHost: View {
    @Binding var workspace: CrossMusicWorkspace

    var body: some View {
        if let entry = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "RestorationWeb") {
            RestorationWebView(entry: entry) { workspace = .sourceCheck }
        } else {
            Text("No se encontró la interfaz local de Restauración.")
        }
    }
}

private struct RestorationWebView: NSViewRepresentable {
    let entry: URL
    let onSourceCheck: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(entry: entry, onSourceCheck: onSourceCheck) }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = WKWebsiteDataStore.nonPersistent()
        configuration.userContentController.addScriptMessageHandler(
            context.coordinator, contentWorld: .page, name: "restoration"
        )
        let view = WKWebView(frame: .zero, configuration: configuration)
        view.navigationDelegate = context.coordinator
        view.loadFileURL(entry, allowingReadAccessTo: entry.deletingLastPathComponent())
        return view
    }

    func updateNSView(_ view: WKWebView, context: Context) {}

    static func dismantleNSView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(
            forName: "restoration", contentWorld: .page
        )
        view.stopLoading()
        coordinator.close()
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandlerWithReply {
        let session = RestorationWebSession(preview: RestorationPreviewController())
        private var panel: NSOpenPanel?
        private var importing = false
        private var closed = false
        let entry: URL
        let onSourceCheck: () -> Void

        init(entry: URL, onSourceCheck: @escaping () -> Void) {
            self.entry = entry
            self.onSourceCheck = onSourceCheck
        }

        func close() {
            closed = true
            panel?.cancel(nil)
            session.close()
        }

        private func chooseAudio(window: NSWindow?, replyHandler: @escaping (Any?, String?) -> Void) {
            guard let window else { replyHandler(nil, "No hay una ventana disponible para abrir audio."); return }
            let picker = NSOpenPanel()
            picker.allowedContentTypes = [.audio]
            picker.allowsMultipleSelection = false
            picker.canChooseDirectories = false
            picker.message = "Se cargarán los primeros 60 segundos. El archivo original no se modifica."
            panel = picker
            importing = true
            picker.beginSheetModal(for: window) { [weak self] response in
                guard let self else { replyHandler(nil, "La sesión se ha cerrado."); return }
                Task { @MainActor in
                    defer { self.importing = false; self.panel = nil }
                    guard !self.closed else { replyHandler(nil, "La sesión se ha cerrado."); return }
                    let state = await self.session.importSelected(response == .OK ? picker.url : nil)
                    guard !self.closed else { replyHandler(nil, "La sesión se ha cerrado."); return }
                    do {
                        let data = try JSONEncoder().encode(state)
                        replyHandler(String(decoding: data, as: UTF8.self), nil)
                    } catch { replyHandler(nil, "No se pudo leer el estado de la importación.") }
                }
            }
        }

        private func isEntry(_ url: URL?) -> Bool {
            url?.isFileURL == true && url?.standardizedFileURL.path == entry.standardizedFileURL.path
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            decisionHandler(action.targetFrame?.isMainFrame == true && isEntry(action.request.url) ? .allow : .cancel)
        }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage,
                                   replyHandler: @escaping (Any?, String?) -> Void) {
            guard message.frameInfo.isMainFrame, isEntry(message.frameInfo.request.url),
                  let json = message.body as? String else {
                replyHandler(nil, "Origen de Restauración inválido.")
                return
            }
            do {
                let request = try RestorationWebRequest.decode(json)
                guard !importing, !closed else {
                    replyHandler(nil, "Hay una importación en curso o la sesión se ha cerrado.")
                    return
                }
                if case .importAudio = request {
                    chooseAudio(window: message.webView?.window, replyHandler: replyHandler)
                    return
                }
                let state = session.apply(request)
                let data = try JSONEncoder().encode(state)
                replyHandler(String(decoding: data, as: UTF8.self), nil)
                if case .openSourceCheck = request { onSourceCheck() }
            } catch {
                replyHandler(nil, "Mensaje de Restauración inválido.")
            }
        }
    }
}
