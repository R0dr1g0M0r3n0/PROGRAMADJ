import AVFoundation
import Combine
import Foundation

enum RestorationPreviewSource: Equatable, Sendable {
    case original
    case processed
}

enum RestorationLoadError: LocalizedError {
    case unreadable
    case unsupportedFormat

    var errorDescription: String? {
        switch self {
        case .unreadable: "No se pudo leer audio de este archivo."
        case .unsupportedFormat: "El formato está fuera de los límites de Restoration (8–384 kHz, 1–32 canales)."
        }
    }
}

extension RestorationAudio {
    /// Reads at most `maximumSeconds` from the start of `url` into memory.
    /// The source file is opened read-only and is never written.
    static func loadBounded(from url: URL, maximumSeconds: Double) throws -> RestorationAudio {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        let file = try AVAudioFile(forReading: url)
        let format = file.processingFormat
        guard format.commonFormat == .pcmFormatFloat32, maximumSeconds.isFinite, maximumSeconds > 0,
              let capacity = AVAudioFrameCount(exactly: min(file.length, Int64(format.sampleRate * maximumSeconds))),
              capacity > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else {
            throw RestorationLoadError.unreadable
        }
        try file.read(into: buffer, frameCount: capacity)
        guard let channels = buffer.floatChannelData else { throw RestorationLoadError.unreadable }
        let frames = Int(buffer.frameLength)
        let channelCount = Int(format.channelCount)
        var interleaved = [Float](repeating: 0, count: frames * channelCount)
        for channel in 0..<channelCount {
            let source = channels[channel]
            for frame in 0..<frames {
                interleaved[frame * channelCount + channel] = source[frame]
            }
        }
        guard frames > 0, let audio = RestorationAudio(
            sampleRate: format.sampleRate, channelCount: channelCount, samples: interleaved
        ) else {
            throw RestorationLoadError.unsupportedFormat
        }
        return audio
    }

    /// Deinterleaves frames `[startFrame, frameCount)` into a standard float buffer.
    func makePCMBuffer(fromFrame startFrame: Int) -> AVAudioPCMBuffer? {
        guard startFrame >= 0, startFrame < frameCount,
              let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate,
                                         channels: AVAudioChannelCount(channelCount)),
              let capacity = AVAudioFrameCount(exactly: frameCount - startFrame),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity),
              let channels = buffer.floatChannelData else { return nil }
        let frames = frameCount - startFrame
        for channel in 0..<channelCount {
            let destination = channels[channel]
            for frame in 0..<frames {
                destination[frame] = samples[(startFrame + frame) * channelCount + channel]
            }
        }
        buffer.frameLength = capacity
        return buffer
    }
}

@MainActor
protocol RestorationPreviewOutput: AnyObject {
    var onConfigurationChange: (() -> Void)? { get set }
    /// Seconds rendered since the most recently scheduled buffer started.
    var elapsedTime: Double? { get }

    func start() throws
    func schedule(_ buffer: AVAudioPCMBuffer, completion: @escaping @MainActor @Sendable () -> Void)
    func stop(shutdown: Bool)
}

/// A/B audition of in-memory Original and Processed audio. Switching source
/// while playing restarts the other buffer at the same frame.
@MainActor
final class RestorationPreviewController: ObservableObject {
    @Published private(set) var isPlaying = false
    @Published private(set) var source: RestorationPreviewSource = .processed
    @Published private(set) var positionFrame = 0
    @Published private(set) var errorMessage: String?

    private let output: RestorationPreviewOutput
    private var scheduledStartFrame = 0
    private var scheduledEndFrame = 0
    private var sampleRate = 0.0
    private var generation: UInt64 = 0

    convenience init() {
        self.init(output: AVFoundationRestorationPreviewOutput())
    }

    init(output: RestorationPreviewOutput) {
        self.output = output
        output.onConfigurationChange = { [weak self] in self?.handleConfigurationChange() }
    }

    func play(_ source: RestorationPreviewSource, history: RestorationHistory) {
        self.source = source
        let audio = Self.audio(for: source, in: history)
        let start = positionFrame < audio.frameCount ? positionFrame : 0
        startPlayback(audio, from: start)
    }

    func switchSource(to source: RestorationPreviewSource, history: RestorationHistory) {
        guard isPlaying else {
            self.source = source
            return
        }
        refreshPosition()
        play(source, history: history)
    }

    func stop() {
        refreshPosition()
        generation &+= 1
        output.stop(shutdown: false)
        isPlaying = false
    }

    /// Stops output and returns to frame zero, e.g. after loading new audio.
    func reset() {
        generation &+= 1
        output.stop(shutdown: true)
        isPlaying = false
        positionFrame = 0
        errorMessage = nil
    }

    func refreshPosition() {
        guard isPlaying, sampleRate > 0, let elapsed = output.elapsedTime else { return }
        let rendered = Int((max(0, elapsed) * sampleRate).rounded())
        positionFrame = min(scheduledStartFrame + rendered, scheduledEndFrame)
    }

    func seconds(_ audio: RestorationAudio) -> Double {
        Double(positionFrame) / audio.sampleRate
    }

    private static func audio(for source: RestorationPreviewSource, in history: RestorationHistory) -> RestorationAudio {
        source == .original ? history.original : history.processedAudio
    }

    private func startPlayback(_ audio: RestorationAudio, from startFrame: Int) {
        generation &+= 1
        let current = generation
        output.stop(shutdown: false)
        guard let buffer = audio.makePCMBuffer(fromFrame: startFrame) else {
            isPlaying = false
            errorMessage = "No hay audio para previsualizar."
            return
        }
        do {
            try output.start()
        } catch {
            output.stop(shutdown: true)
            isPlaying = false
            errorMessage = "La salida de audio no está disponible: \(error.localizedDescription)"
            return
        }
        scheduledStartFrame = startFrame
        scheduledEndFrame = audio.frameCount
        sampleRate = audio.sampleRate
        positionFrame = startFrame
        output.schedule(buffer) { [weak self] in
            guard let self, self.generation == current else { return }
            self.generation &+= 1
            self.positionFrame = self.scheduledEndFrame
            self.output.stop(shutdown: false)
            self.isPlaying = false
        }
        isPlaying = true
        errorMessage = nil
    }

    private func handleConfigurationChange() {
        guard isPlaying else { return }
        refreshPosition()
        generation &+= 1
        output.stop(shutdown: true)
        isPlaying = false
        errorMessage = "El dispositivo de audio cambió. Pulsá Reproducir para reconectar."
    }
}

@MainActor
private final class AVFoundationRestorationPreviewOutput: RestorationPreviewOutput {
    var onConfigurationChange: (() -> Void)?

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var connectedFormat: AVAudioFormat?
    private var configurationObserver: NSObjectProtocol?

    init() {
        engine.attach(player)
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.onConfigurationChange?() }
        }
    }

    deinit {
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
        }
    }

    var elapsedTime: Double? {
        guard let renderTime = player.lastRenderTime,
              let playerTime = player.playerTime(forNodeTime: renderTime),
              playerTime.sampleRate > 0 else { return nil }
        return Double(playerTime.sampleTime) / playerTime.sampleRate
    }

    func start() throws {
        if connectedFormat == nil {
            engine.connect(player, to: engine.mainMixerNode, format: nil)
        }
        if !engine.isRunning { try engine.start() }
    }

    func schedule(_ buffer: AVAudioPCMBuffer, completion: @escaping @MainActor @Sendable () -> Void) {
        // scheduleBuffer requires the player's output format to match the buffer;
        // the main mixer performs any sample-rate conversion to the device.
        if connectedFormat != buffer.format {
            player.stop()
            engine.disconnectNodeOutput(player)
            engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
            connectedFormat = buffer.format
        }
        player.scheduleBuffer(buffer, at: nil, options: [], completionCallbackType: .dataPlayedBack) { _ in
            Task { @MainActor in completion() }
        }
        player.play()
    }

    func stop(shutdown: Bool) {
        player.stop()
        if shutdown { engine.stop() }
    }
}
