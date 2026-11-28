import Foundation
import AVFoundation

enum RestorationWebRequest {
    case state, spectrum
    case previewLowPass(RestorationLowPassSettings)
    case approve, discard, undo, redo
    case setSource(RestorationWebSource)
    case play, stop, openSourceCheck, importAudio

    static let version = 1

    private struct Message: Decodable {
        enum Action: String, Decodable {
            case state, spectrum, previewLowPass, approve, discard, undo, redo, setSource, play, stop, openSourceCheck, importAudio
        }

        let version: Int
        let action: Action
        let cutoffHz: Double?
        let fftSize: Int?
        let overlap: Int?
        let source: RestorationWebSource?
    }

    private enum RequestError: Error { case invalidMessage }

    static func decode(_ json: String) throws -> Self {
        guard json.utf8.count <= 4096 else { throw RequestError.invalidMessage }
        guard let object = try JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              Set(object.keys).isSubset(of: ["version", "action", "cutoffHz", "fftSize", "overlap", "source"]) else {
            throw RequestError.invalidMessage
        }
        let message = try JSONDecoder().decode(Message.self, from: Data(json.utf8))
        guard message.version == version else { throw RequestError.invalidMessage }
        let hasFilter = message.cutoffHz != nil || message.fftSize != nil || message.overlap != nil
        guard message.action == .previewLowPass || !hasFilter,
              message.action == .setSource || message.source == nil else { throw RequestError.invalidMessage }

        switch message.action {
        case .state: return .state
        case .spectrum: return .spectrum
        case .approve: return .approve
        case .discard: return .discard
        case .undo: return .undo
        case .redo: return .redo
        case .play: return .play
        case .stop: return .stop
        case .openSourceCheck: return .openSourceCheck
        case .importAudio: return .importAudio
        case .setSource:
            guard let source = message.source else { throw RequestError.invalidMessage }
            return .setSource(source)
        case .previewLowPass:
            guard let cutoffHz = message.cutoffHz, let fftSize = message.fftSize, let overlap = message.overlap,
                  let framing = RestorationSTFTSettings(fftSize: fftSize, overlap: overlap),
                  let settings = RestorationLowPassSettings(framing: framing, cutoffHz: cutoffHz)
            else { throw RequestError.invalidMessage }
            return .previewLowPass(settings)
        }
    }
}

enum RestorationWebSource: String, Codable {
    case original, processed

    var native: RestorationPreviewSource { self == .original ? .original : .processed }
}

struct RestorationWebSpectrum: Codable {
    let sampleRate: Double
    let fftSize: Int
    let hopSize: Int
    let sourceFrameCount: Int
    let frameCount: Int
    let firstFrameStart: Int
    /// Peak envelope from the native audio buffer, one value per display column.
    let waveform: [Float]
    let channelWaveforms: [[Float]]
    /// One little-endian Float32 buffer per channel, ordered [frame][bin][real, imaginary].
    let channels: [Data]

    private enum CaptureError: Error { case incompleteFrames }

    static func capture(_ audio: RestorationAudio) throws -> Self {
        // Preserve full native frames for the bounded imported buffer or demonstration.
        let settings = RestorationSTFTSettings(fftSize: 1024, overlap: 4)!
        let fftSize = settings.fftSize
        let hopSize = settings.hopSize
        let firstFrameStart = hopSize - fftSize
        let frames = (audio.frameCount - firstFrameStart + hopSize - 1) / hopSize
        let binCount = fftSize / 2 + 1
        let frameBytes = binCount * 8
        var channels = (0..<audio.channelCount).map { _ in Data(count: frames * frameBytes) }
        var nextFrame = Array(repeating: 0, count: audio.channelCount)
        let waveformColumns = min(1200, max(1, audio.frameCount / 128))
        var waveform = [Float](repeating: 0, count: waveformColumns)
        var channelWaveforms = Array(repeating: [Float](repeating: 0, count: waveformColumns), count: audio.channelCount)
        for column in 0..<waveformColumns {
            let start = column * audio.frameCount / waveformColumns
            let end = max(start + 1, (column + 1) * audio.frameCount / waveformColumns)
            for frame in start..<min(end, audio.frameCount) {
                let offset = frame * audio.channelCount
                for channel in 0..<audio.channelCount {
                    let peak = abs(audio.samples[offset + channel])
                    waveform[column] = max(waveform[column], peak)
                    channelWaveforms[channel][column] = max(channelWaveforms[channel][column], peak)
                }
            }
        }
        _ = try RestorationEngineProcessor.processSTFT(audio, settings: settings) { frame in
            let channel = frame.channelIndex
            guard channels.indices.contains(channel), nextFrame[channel] < frames,
                  frame.frameIndex == UInt64(nextFrame[channel]),
                  frame.real.count == binCount, frame.imaginary.count == binCount else { return false }
            let offset = nextFrame[channel] * frameBytes
            channels[channel].withUnsafeMutableBytes { (bytes: UnsafeMutableRawBufferPointer) in
                for bin in 0..<binCount {
                    bytes.storeBytes(of: frame.real[bin].bitPattern.littleEndian, toByteOffset: offset + 8 * bin, as: UInt32.self)
                    bytes.storeBytes(of: frame.imaginary[bin].bitPattern.littleEndian, toByteOffset: offset + 8 * bin + 4, as: UInt32.self)
                }
            }
            nextFrame[channel] += 1
            return true
        }
        guard nextFrame.allSatisfy({ $0 == frames }) else { throw CaptureError.incompleteFrames }
        return Self(sampleRate: audio.sampleRate, fftSize: fftSize, hopSize: hopSize,
                    sourceFrameCount: audio.frameCount, frameCount: frames,
                    firstFrameStart: firstFrameStart, waveform: waveform, channelWaveforms: channelWaveforms, channels: channels)
    }
}

struct RestorationWebSnapshot: Codable {
    struct Failure: Codable {
        let message: String
        let engineCode: Int?
    }

    let version: Int
    let fileName: String
    let fileFormat: String
    let sourceDurationSeconds: Double
    let importLimitSeconds: Double
    let durationSeconds: Double
    let positionSeconds: Double
    let sampleRate: Double
    let channelCount: Int
    let source: RestorationWebSource
    let isPlaying: Bool
    let steps: [RestorationOperation]
    let pending: RestorationOperation?
    let canUndo: Bool
    let canRedo: Bool
    let error: Failure?
    let spectrumRevision: Int
    let spectrum: RestorationWebSpectrum?
    let spectrumError: String?
}

@MainActor
final class RestorationWebSession {
    private(set) var history: RestorationHistory
    private let preview: RestorationPreviewController
    private var error: RestorationWebSnapshot.Failure?
    private var spectrumRevision = 0
    private var fileName = "Tonos estéreo (demostración)"
    private var fileFormat = "PCM"
    private var sourceDurationSeconds = 2.0
    private var importGeneration = 0
    static let importLimitSeconds = 60.0

    func importSelected(_ url: URL?) async -> RestorationWebSnapshot {
        guard let url else { return snapshot() }
        importGeneration += 1
        let generation = importGeneration
        do {
            let loaded = try await Task.detached(priority: .userInitiated) {
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                let file = try AVAudioFile(forReading: url)
                // Bound allocation before the shared loader allocates its PCM buffer.
                guard file.processingFormat.sampleRate <= 384_000,
                      file.processingFormat.channelCount <= 32,
                      min(Double(file.length), file.processingFormat.sampleRate * 60) * Double(file.processingFormat.channelCount) <= 12_000_000 else {
                    throw RestorationLoadError.unsupportedFormat
                }
                let duration = Double(file.length) / file.processingFormat.sampleRate
                let audio = try RestorationAudio.loadBounded(from: url, maximumSeconds: 60)
                return (audio, duration)
            }.value
            guard generation == importGeneration else { return snapshot() }
            preview.reset()
            history = RestorationHistory(original: loaded.0)
            preview.switchSource(to: .original, history: history)
            fileName = url.lastPathComponent
            fileFormat = url.pathExtension.uppercased()
            sourceDurationSeconds = loaded.1
            error = nil
            spectrumRevision += 1
        } catch {
            if generation == importGeneration {
                self.error = .init(message: "No se pudo abrir el audio. Compruebe el formato y los permisos. La sesión anterior se conserva.", engineCode: nil)
            }
        }
        return snapshot()
    }

    init(preview: RestorationPreviewController) {
        self.preview = preview
        history = RestorationHistory(original: Self.demoAudio())
    }

    func apply(_ request: RestorationWebRequest) -> RestorationWebSnapshot {
        if case .spectrum = request {
            let audio = preview.source == .original ? history.original : history.processedAudio
            do {
                return snapshot(spectrum: try RestorationWebSpectrum.capture(audio))
            } catch let failure as RestorationEngineError {
                return snapshot(spectrumError: failure.message)
            } catch {
                return snapshot(spectrumError: "No se pudieron leer los frames STFT.")
            }
        }
        do {
            try perform(request)
        } catch let RestorationHistoryError.engine(failure) {
            self.error = .init(message: failure.message, engineCode: failure.code)
        } catch {
            self.error = .init(message: "No se pudo aplicar el paso. Revisá el historial.", engineCode: nil)
        }
        return snapshot()
    }

    func close() { importGeneration += 1; preview.reset() }

    private func snapshot(spectrum: RestorationWebSpectrum? = nil, spectrumError: String? = nil) -> RestorationWebSnapshot {
        let original = history.original
        preview.refreshPosition()
        return RestorationWebSnapshot(
            version: RestorationWebRequest.version,
            fileName: fileName, fileFormat: fileFormat, sourceDurationSeconds: sourceDurationSeconds,
            importLimitSeconds: Self.importLimitSeconds,
            durationSeconds: Double(original.frameCount) / original.sampleRate,
            positionSeconds: preview.seconds(original), sampleRate: original.sampleRate,
            channelCount: original.channelCount, source: preview.source == .original ? .original : .processed,
            isPlaying: preview.isPlaying, steps: history.steps, pending: history.pending?.operation,
            canUndo: history.canUndo, canRedo: history.canRedo,
            error: error ?? preview.errorMessage.map { .init(message: $0, engineCode: nil) },
            spectrumRevision: spectrumRevision, spectrum: spectrum, spectrumError: spectrumError
        )
    }

    private func perform(_ request: RestorationWebRequest) throws {
        if case .state = request { return }
        error = nil
        switch request {
        case .state, .spectrum, .importAudio: break
        case let .setSource(source):
            if preview.source != source.native { spectrumRevision += 1 }
            preview.switchSource(to: source.native, history: history)
        case .play:
            if !preview.isPlaying { preview.play(preview.source, history: history) }
        case .stop: preview.stop()
        case .openSourceCheck: close()
        case let .previewLowPass(settings):
            try history.preview(.lowPass(settings: settings), using: RestorationEngineProcessor.process)
            refreshProcessedPlayback()
        case .approve: try history.approvePending()
        case .discard:
            history.discardPending()
            refreshProcessedPlayback()
        case .undo:
            try history.undo(using: RestorationEngineProcessor.process)
            refreshProcessedPlayback()
        case .redo:
            try history.redo(using: RestorationEngineProcessor.process)
            refreshProcessedPlayback()
        }
    }

    private func refreshProcessedPlayback() {
        if preview.source == .processed { spectrumRevision += 1 }
        if preview.isPlaying && preview.source == .processed {
            preview.switchSource(to: .processed, history: history)
        }
    }

    private static func demoAudio() -> RestorationAudio {
        let rate = 48_000.0
        let frameCount = 96_000
        var samples: [Float] = []
        samples.reserveCapacity(frameCount * 2)
        for frame in 0..<frameCount {
            let time = Double(frame) / rate
            let fade = min(1, Double(min(frame, frameCount - 1 - frame)) / 480)
            let low = sin(2 * Double.pi * 375 * time)
            let mid = sin(2 * Double.pi * (1_200 + 90 * sin(2 * Double.pi * 0.7 * time)) * time)
            let high = sin(2 * Double.pi * 6_000 * time)
            let air = sin(2 * Double.pi * 10_500 * time) * (0.5 + 0.5 * sin(2 * Double.pi * 1.2 * time))
            let transient = frame % 9_600 < 180 ? 0.16 * sin(2 * Double.pi * 8_000 * time) : 0
            samples.append(Float(fade * (0.16 * low + 0.09 * mid + 0.08 * high + 0.035 * air + transient)))
            samples.append(Float(fade * (0.12 * low - 0.08 * mid - 0.11 * high + 0.028 * air - transient)))
        }
        return RestorationAudio(sampleRate: rate, channelCount: 2, samples: samples)!
    }
}
