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
    @State private var lowPassCutoffText = "2000"
    @State private var lowPassFFTSize = 1024
    @State private var lowPassOverlap = 4
    @State private var isLoading = false
    @State private var importerPresented = false
    @State private var errorMessage: String?
    @State private var originalPeak = ""
    @State private var processedPeak = ""

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                sourceSummary
                spectralEditor
                Spacer()
                transport
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            Divider().overlay(Color.white.opacity(0.08))
            ScrollView { sidePanel }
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
            if history == nil {
                loadDemo()
            }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(40))
                preview.refreshPosition()
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Workspace Restoration")
    }

    private var spectralEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("SPECTRAL EDITOR")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.58))
                Spacer()
                Text(history == nil ? "NO SOURCE" : "ORIGINAL / PROCESSED")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.cyan.opacity(0.8))
            }
            WaveformStrip(audio: history?.processedAudio)
                .frame(minHeight: 220, maxHeight: 300)
                .background(Color.black.opacity(0.38), in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.white.opacity(0.1)))
                .accessibilityLabel("Waveform del audio procesado")
            HStack {
                Text("0:00")
                Spacer()
                Text(history.map { timeLabel(Double($0.original.frameCount) / $0.original.sampleRate) } ?? "0:00")
            }
            .font(.system(size: 10, design: .monospaced))
            .foregroundStyle(.white.opacity(0.48))
        }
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
                Button("Previsualizar") { previewOperation(.gain(decibels: gainDecibels)) }
                    .accessibilityLabel("Previsualizar ganancia")
                    .font(.system(size: 11))
            }
            .disabled(history == nil || isLoading)

            lowPassControls
                .disabled(history == nil || isLoading)

            HStack {
                Button("Aprobar") { approve() }
                Button("Descartar") { discard() }
            }
            .font(.system(size: 11))
            .disabled(history?.pending == nil || isLoading)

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
                        historyRow(historyTitle(step), isCurrent: index == history.steps.count - 1 && history.pending == nil)
                    }
                    if let pending = history.pending {
                        historyRow("\(historyTitle(pending.operation)) · pendiente", isCurrent: true, isPending: true)
                    }
                }
            } else {
                Text("Abrí un audio para empezar.").font(.system(size: 11)).foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var lowPassControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Paso bajo espectral").font(.system(size: 12, weight: .semibold))
            HStack {
                Text("Corte (Hz)")
                Spacer()
                TextField("Corte (Hz)", text: $lowPassCutoffText)
                    .labelsHidden()
                    .accessibilityLabel("Frecuencia de corte en hercios")
                    .multilineTextAlignment(.trailing)
                    .frame(width: 90)
                    .onSubmit { previewLowPass() }
            }
            Picker("Tamaño FFT", selection: $lowPassFFTSize) {
                ForEach((4...14).map { 1 << $0 }, id: \.self) { size in
                    Text(verbatim: String(size)).tag(size)
                }
            }
            Picker("Solapamiento", selection: $lowPassOverlap) {
                ForEach(RestorationSTFTSettings.overlaps.sorted(), id: \.self) { overlap in
                    Text("\(overlap)×").tag(overlap)
                }
            }
            Button("Previsualizar") { previewLowPass() }
                .accessibilityLabel("Previsualizar paso bajo espectral")
        }
        .font(.system(size: 11))
    }

    private func historyTitle(_ operation: RestorationOperation) -> String {
        guard case let .lowPass(settings) = operation else { return operation.title }
        return "\(operation.title) · FFT \(settings.framing.fftSize) · \(settings.framing.overlap)×"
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

    private func loadDemo() {
        let sampleRate = 48_000.0
        let frameCount = 96_000
        var samples: [Float] = []
        samples.reserveCapacity(frameCount * 2)
        for frame in 0..<frameCount {
            let time = Double(frame) / sampleRate
            let fade = min(1, Double(min(frame, frameCount - 1 - frame)) / 480)
            let low = sin(2 * Double.pi * 375 * time)
            let high = sin(2 * Double.pi * 6_000 * time)
            samples.append(Float(fade * (0.18 * low + 0.10 * high)))
            samples.append(Float(fade * (0.13 * low - 0.14 * high)))
        }
        guard let audio = RestorationAudio(sampleRate: sampleRate, channelCount: 2, samples: samples) else { return }
        history = RestorationHistory(original: audio)
        sourceName = "Restoration Demo · STFT native"
        originalPeak = peakLabel(audio)
        processedPeak = originalPeak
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
        } catch let RestorationHistoryError.engine(error) {
            errorMessage = "\(error.message) (código \(error.code))"
        } catch {
            errorMessage = "No se pudo aplicar el paso: \(error)"
        }
    }

    private func previewLowPass() {
        guard let sampleRate = history?.original.sampleRate, !isLoading else { return }
        let nyquist = sampleRate / 2
        let input = lowPassCutoffText.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard let cutoffHz = Double(input), cutoffHz < nyquist,
              let framing = RestorationSTFTSettings(fftSize: lowPassFFTSize, overlap: lowPassOverlap),
              let settings = RestorationLowPassSettings(framing: framing, cutoffHz: cutoffHz) else {
            errorMessage = "Usá un corte mayor que 0 y menor que \(nyquist.formatted()) Hz."
            return
        }
        previewOperation(.lowPass(settings: settings))
    }

    private func previewOperation(_ operation: RestorationOperation) {
        mutateHistory { try $0.preview(operation, using: RestorationEngineProcessor.process) }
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

private struct WaveformStrip: View {
    let audio: RestorationAudio?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Canvas { context, size in
                    let midY = size.height / 2
                    var grid = Path()
                    for division in 0...10 {
                        let x = size.width * CGFloat(division) / 10
                        grid.move(to: CGPoint(x: x, y: 0))
                        grid.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    grid.move(to: CGPoint(x: 0, y: midY))
                    grid.addLine(to: CGPoint(x: size.width, y: midY))
                    context.stroke(grid, with: .color(.white.opacity(0.08)), lineWidth: 1)

                    guard let audio else { return }
                    let columns = max(1, Int(size.width.rounded()))
                    let framesPerColumn = max(1, audio.frameCount / columns)
                    var waveform = Path()
                    for column in 0..<columns {
                        let start = column * framesPerColumn
                        let end = min(audio.frameCount, start + framesPerColumn)
                        guard start < end else { continue }
                        var peak: Float = 0
                        for frame in start..<end {
                            let offset = frame * audio.channelCount
                            for channel in 0..<audio.channelCount {
                                peak = max(peak, abs(audio.samples[offset + channel]))
                            }
                        }
                        let x = size.width * CGFloat(column) / CGFloat(max(1, columns - 1))
                        let height = min(1, CGFloat(peak)) * (size.height * 0.44)
                        if column == 0 { waveform.move(to: CGPoint(x: x, y: midY - height)) }
                        else { waveform.addLine(to: CGPoint(x: x, y: midY - height)) }
                    }
                    for column in stride(from: columns - 1, through: 0, by: -1) {
                        let start = column * framesPerColumn
                        let end = min(audio.frameCount, start + framesPerColumn)
                        guard start < end else { continue }
                        var peak: Float = 0
                        for frame in start..<end {
                            let offset = frame * audio.channelCount
                            for channel in 0..<audio.channelCount {
                                peak = max(peak, abs(audio.samples[offset + channel]))
                            }
                        }
                        let x = size.width * CGFloat(column) / CGFloat(max(1, columns - 1))
                        let height = min(1, CGFloat(peak)) * (size.height * 0.44)
                        waveform.addLine(to: CGPoint(x: x, y: midY + height))
                    }
                    context.fill(waveform, with: .color(.cyan.opacity(0.34)))
                    context.stroke(waveform, with: .color(.cyan.opacity(0.95)), lineWidth: 1)
                }
                if audio == nil {
                    Text("NO AUDIO SOURCE")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.42))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
        }
    }
}
