import SwiftUI
import UniformTypeIdentifiers

enum CrossMusicWorkspace: String, CaseIterable, Identifiable {
    case sourceCheck
    case restoration

    var id: String { rawValue }

    var label: String {
        switch self {
        case .sourceCheck: "Source Check"
        case .restoration: "Restoration"
        }
    }
}

struct RestorationWorkspaceView: View {
    static let maximumLoadSeconds = 60.0

    @StateObject private var preview = RestorationPreviewController()
    @State private var history: RestorationHistory?
    @State private var sourceName: String?
    @State private var gainDecibels = 0.0
    @State private var isLoading = false
    @State private var importerPresented = false
    @State private var errorMessage: String?
    @State private var originalPeak = ""
    @State private var processedPeak = ""

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                sourceSummary
                Spacer()
                transport
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            Divider().overlay(Color.white.opacity(0.08))
            sidePanel
                .frame(width: 280)
                .background(Color.black.opacity(0.22))
        }
        .fileImporter(isPresented: $importerPresented, allowedContentTypes: [.audio], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first { load(url) }
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(40))
                preview.refreshPosition()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Workspace Restoration")
    }

    private var sourceSummary: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(sourceName ?? "Sin audio cargado")
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)
                Spacer()
                Button(isLoading ? "Cargando…" : "Abrir audio…") { importerPresented = true }
                    .disabled(isLoading)
            }
            if let history {
                let original = history.original
                Text("\(Int(original.sampleRate)) Hz · \(original.channelCount) canal(es) · \(timeLabel(Double(original.frameCount) / original.sampleRate)) en memoria")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
                Text("Pico procesado: \(processedPeak) · Original: \(originalPeak)")
                    .font(.system(size: 11).monospacedDigit()).foregroundStyle(.secondary)
            }
            Text("Se cargan como máximo los primeros \(Int(Self.maximumLoadSeconds)) s. El archivo fuente se abre solo para lectura y nunca se modifica; el historial vive en memoria.")
                .font(.system(size: 10)).foregroundStyle(.white.opacity(0.5))
            if let message = errorMessage ?? preview.errorMessage {
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 11)).foregroundStyle(.orange)
            }
        }
    }

    private var transport: some View {
        HStack(spacing: 14) {
            Button {
                guard let history else { return }
                if preview.isPlaying { preview.stop() } else { preview.play(preview.source, history: history) }
            } label: {
                Label(preview.isPlaying ? "Detener" : "Reproducir", systemImage: preview.isPlaying ? "stop.fill" : "play.fill")
            }
            .disabled(history == nil)
            .keyboardShortcut(.space, modifiers: [])

            Picker("Escuchar", selection: Binding(
                get: { preview.source },
                set: { source in
                    if let history { preview.switchSource(to: source, history: history) }
                }
            )) {
                Text("Original").tag(RestorationPreviewSource.original)
                Text("Procesado").tag(RestorationPreviewSource.processed)
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
            .disabled(history == nil)
            .accessibilityLabel("Fuente de escucha")

            if let history {
                Text(timeLabel(preview.seconds(history.original)))
                    .font(.system(size: 13, weight: .medium).monospacedDigit())
            }
        }
    }

    private var sidePanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("MÓDULOS").font(.system(size: 10, weight: .bold)).tracking(1).foregroundStyle(.white.opacity(0.58))
            Text("Utilidad").font(.system(size: 12, weight: .semibold))
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Ganancia")
                    Spacer()
                    Text(String(format: "%+.1f dB", gainDecibels)).monospacedDigit()
                }
                .font(.system(size: 11))
                Slider(value: $gainDecibels, in: -24...12, step: 0.5)
                    .accessibilityLabel("Ganancia en decibelios")
                HStack {
                    Button("Previsualizar") { previewGain() }
                    Button("Aprobar") { approve() }
                        .disabled(history?.pending == nil)
                    Button("Descartar") { discard() }
                        .disabled(history?.pending == nil)
                }
                .font(.system(size: 11))
            }
            .disabled(history == nil)

            Divider().overlay(Color.white.opacity(0.08))
            HStack {
                Text("HISTORIAL").font(.system(size: 10, weight: .bold)).tracking(1).foregroundStyle(.white.opacity(0.58))
                Spacer()
                Button { undo() } label: { Image(systemName: "arrow.uturn.backward") }
                    .disabled(!(history?.canUndo ?? false))
                    .accessibilityLabel("Deshacer")
                Button { redo() } label: { Image(systemName: "arrow.uturn.forward") }
                    .disabled(!(history?.canRedo ?? false))
                    .accessibilityLabel("Rehacer")
            }
            if let history {
                VStack(alignment: .leading, spacing: 4) {
                    historyRow("Original", isCurrent: history.steps.isEmpty && history.pending == nil)
                    ForEach(Array(history.steps.enumerated()), id: \.offset) { index, step in
                        historyRow(step.title, isCurrent: index == history.steps.count - 1 && history.pending == nil)
                    }
                    if let pending = history.pending {
                        historyRow("\(pending.operation.title) · pendiente", isCurrent: true, isPending: true)
                    }
                }
            } else {
                Text("Abrí un audio para empezar.").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(14)
    }

    private func historyRow(_ title: String, isCurrent: Bool, isPending: Bool = false) -> some View {
        HStack {
            Text(title).italic(isPending)
            Spacer()
            if isCurrent { Image(systemName: "checkmark").foregroundStyle(.cyan) }
        }
        .font(.system(size: 11))
        .padding(.vertical, 4).padding(.horizontal, 6)
        .background(isCurrent ? Color.cyan.opacity(0.16) : .clear, in: RoundedRectangle(cornerRadius: 4))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private func load(_ url: URL) {
        isLoading = true
        errorMessage = nil
        preview.reset()
        Task {
            do {
                let audio = try await Task.detached(priority: .userInitiated) {
                    try RestorationAudio.loadBounded(from: url, maximumSeconds: Self.maximumLoadSeconds)
                }.value
                history = RestorationHistory(original: audio)
                sourceName = url.deletingPathExtension().lastPathComponent
                gainDecibels = 0
                originalPeak = peakLabel(audio)
                processedPeak = originalPeak
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
        }
    }

    private func mutateHistory(_ body: (inout RestorationHistory) throws -> Void) {
        guard var candidate = history else { return }
        let wasPlaying = preview.isPlaying
        do {
            try body(&candidate)
            history = candidate
            processedPeak = peakLabel(candidate.processedAudio)
            errorMessage = nil
            if wasPlaying { preview.switchSource(to: preview.source, history: candidate) }
        } catch {
            errorMessage = "No se pudo aplicar el paso: \(error)"
        }
    }

    private func previewGain() {
        mutateHistory { try $0.preview(.gain(decibels: gainDecibels), using: RestorationEngineProcessor.process) }
    }

    private func approve() { mutateHistory { try $0.approvePending() } }
    private func discard() { mutateHistory { $0.discardPending() } }
    private func undo() { mutateHistory { try $0.undo(using: RestorationEngineProcessor.process) } }
    private func redo() { mutateHistory { try $0.redo(using: RestorationEngineProcessor.process) } }

    private func peakLabel(_ audio: RestorationAudio) -> String {
        let peak = audio.samples.reduce(Float(0)) { max($0, abs($1)) }
        guard peak > 0 else { return "−∞ dBFS" }
        let decibels = 20 * log10(Double(peak))
        return String(format: "%+.1f dBFS", decibels) + (peak > 1 ? " (satura)" : "")
    }

    private func timeLabel(_ seconds: Double) -> String {
        let minutes = Int(seconds) / 60
        return String(format: "%d:%06.3f", minutes, seconds - Double(minutes * 60))
    }
}
