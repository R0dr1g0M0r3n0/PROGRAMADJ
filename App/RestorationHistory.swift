import Foundation

/// Immutable interleaved float audio held in memory for Restoration.
struct RestorationAudio: Equatable, Sendable {
    let sampleRate: Double
    let channelCount: Int
    let samples: [Float]

    init?(sampleRate: Double, channelCount: Int, samples: [Float]) {
        guard sampleRate.isFinite, (8_000...384_000).contains(sampleRate),
              (1...32).contains(channelCount),
              samples.count % channelCount == 0,
              samples.allSatisfy(\.isFinite) else { return nil }
        self.sampleRate = sampleRate
        self.channelCount = channelCount
        self.samples = samples
    }

    var frameCount: Int { samples.count / channelCount }

    func hasSameFormat(as other: RestorationAudio) -> Bool {
        sampleRate == other.sampleRate && channelCount == other.channelCount &&
            samples.count == other.samples.count
    }
}

/// Validated STFT/OLA framing. Mirrors the Engine contract in
/// `API/audioforge/stft.h`; the Engine remains the authoritative validator.
struct RestorationSTFTSettings: Equatable, Sendable {
    static let fftSizeRange = 16...16_384
    static let overlaps: Set<Int> = [4, 8, 16]

    let fftSize: Int
    let overlap: Int

    init?(fftSize: Int, overlap: Int) {
        guard Self.fftSizeRange.contains(fftSize), fftSize.nonzeroBitCount == 1,
              Self.overlaps.contains(overlap) else { return nil }
        self.fftSize = fftSize
        self.overlap = overlap
    }

    var hopSize: Int { fftSize / overlap }
}

/// One user-approved processing operation.
enum RestorationOperation: Equatable, Sendable {
    case gain(decibels: Double)
    /// STFT analysis + overlap-add resynthesis with no spectral change. It is
    /// the replayable foundation for future spectral modules.
    case stft(RestorationSTFTSettings)

    static let gainRangeDecibels: ClosedRange<Double> = -60...24

    var isValid: Bool {
        switch self {
        case .gain: linearGain != nil
        case .stft: true
        }
    }

    /// Linear multiplier, or `nil` when the operation is outside its bounded range.
    var linearGain: Float? {
        guard case let .gain(decibels) = self,
              decibels.isFinite, Self.gainRangeDecibels.contains(decibels) else { return nil }
        let gain = Float(pow(10, decibels / 20))
        return gain.isFinite ? gain : nil
    }

    var title: String {
        switch self {
        case let .gain(decibels):
            String(format: "Ganancia %+.1f dB", decibels)
        case let .stft(settings):
            "STFT identidad \(settings.fftSize) × \(settings.overlap)"
        }
    }
}

/// Failure reported by the Engine through the Bridge, with its error code.
struct RestorationEngineError: Error, Equatable, Sendable {
    let code: Int
    let message: String
}

enum RestorationHistoryError: Error, Equatable {
    case invalidOperation
    case processingFailed
    case formatChanged
    case noPendingPreview
    case nothingToUndo
    case nothingToRedo
    case engine(RestorationEngineError)
}

/// Applies one operation to audio. Implementations must not mutate their input.
typealias RestorationProcessor = (RestorationAudio, RestorationOperation) throws -> RestorationAudio

struct RestorationPendingPreview: Equatable, Sendable {
    let operation: RestorationOperation
    let audio: RestorationAudio
}

/// Non-destructive Restoration history: Original → ordered approved steps,
/// plus at most one pending preview awaiting approval. Approved states are
/// re-derived from Original by replaying operations, so only the current state
/// and the pending candidate are held in memory.
struct RestorationHistory: Equatable, Sendable {
    let original: RestorationAudio
    private(set) var steps: [RestorationOperation] = []
    private(set) var redoSteps: [RestorationOperation] = []
    private(set) var current: RestorationAudio
    private(set) var pending: RestorationPendingPreview?

    init(original: RestorationAudio) {
        self.original = original
        current = original
    }

    var canUndo: Bool { !steps.isEmpty }
    var canRedo: Bool { !redoSteps.isEmpty }

    /// Audio auditioned as "processed": the pending candidate, else the approved state.
    var processedAudio: RestorationAudio { pending?.audio ?? current }

    mutating func preview(_ operation: RestorationOperation, using processor: RestorationProcessor) throws {
        let audio = try Self.apply(operation, to: current, using: processor)
        pending = RestorationPendingPreview(operation: operation, audio: audio)
    }

    mutating func approvePending() throws {
        guard let pending else { throw RestorationHistoryError.noPendingPreview }
        steps.append(pending.operation)
        current = pending.audio
        redoSteps.removeAll()
        self.pending = nil
    }

    mutating func discardPending() {
        pending = nil
    }

    mutating func undo(using processor: RestorationProcessor) throws {
        guard let last = steps.last else { throw RestorationHistoryError.nothingToUndo }
        let remaining = Array(steps.dropLast())
        var audio = original
        for operation in remaining {
            audio = try Self.apply(operation, to: audio, using: processor)
        }
        steps = remaining
        redoSteps.append(last)
        current = audio
        pending = nil
    }

    mutating func redo(using processor: RestorationProcessor) throws {
        guard let next = redoSteps.last else { throw RestorationHistoryError.nothingToRedo }
        let audio = try Self.apply(next, to: current, using: processor)
        redoSteps.removeLast()
        steps.append(next)
        current = audio
        pending = nil
    }

    private static func apply(
        _ operation: RestorationOperation,
        to audio: RestorationAudio,
        using processor: RestorationProcessor
    ) throws -> RestorationAudio {
        guard operation.isValid else { throw RestorationHistoryError.invalidOperation }
        let result: RestorationAudio
        do {
            result = try processor(audio, operation)
        } catch let error as RestorationEngineError {
            throw RestorationHistoryError.engine(error)
        } catch {
            throw RestorationHistoryError.processingFailed
        }
        guard result.hasSameFormat(as: audio) else { throw RestorationHistoryError.formatChanged }
        return result
    }
}
