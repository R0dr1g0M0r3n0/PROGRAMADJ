import Foundation

/// One analysis frame handed to a spectral operation. `real` and `imaginary`
/// hold bins 0...fftSize/2 of the unnormalized DFT of a Hann-windowed frame and
/// may be edited in place. The buffers are only valid during the call.
struct RestorationSpectrumFrame {
    let real: UnsafeMutableBufferPointer<Float>
    let imaginary: UnsafeMutableBufferPointer<Float>
    let channelIndex: Int
    let frameIndex: UInt64
}

/// Per-frame spectral operation. Return `false` to abort processing.
typealias RestorationSpectrumHandler = (RestorationSpectrumFrame) -> Bool

/// Engine-backed processor: every operation runs through the Bridge's wrappers
/// of the Engine C ABI on an in-memory copy. Source files are never touched.
enum RestorationEngineProcessor {
    static let process: RestorationProcessor = { audio, operation in
        switch operation {
        case .gain:
            guard let gain = operation.linearGain else { throw RestorationHistoryError.invalidOperation }
            return try applyGain(audio, gain: gain)
        case let .stft(settings):
            return try processSTFT(audio, settings: settings)
        case let .lowPass(settings):
            return try applyLowPass(audio, settings: settings)
        }
    }

    private static func applyLowPass(
        _ audio: RestorationAudio, settings: RestorationLowPassSettings
    ) throws -> RestorationAudio {
        let sampleRate = try engineSampleRate(audio)
        let input = audio.samples.withUnsafeBytes { Data($0) }
        let output = try bridged {
            try AudioForgeBridge.processLowPassSTFTSamples(
                input,
                frameCount: UInt64(audio.frameCount),
                channelCount: UInt32(audio.channelCount),
                sampleRate: sampleRate,
                fftSize: UInt32(settings.framing.fftSize),
                overlap: UInt32(settings.framing.overlap),
                cutoffHz: settings.cutoffHz
            )
        }
        return try audioFromEngine(output, like: audio)
    }

    static func applyGain(_ audio: RestorationAudio, gain: Float) throws -> RestorationAudio {
        let sampleRate = try engineSampleRate(audio)
        let output = try bridged {
            try audio.samples.withUnsafeBytes { input in
                try AudioForgeBridge.applyGain(
                    toSamples: Data(input),
                    frameCount: UInt64(audio.frameCount),
                    channelCount: UInt32(audio.channelCount),
                    sampleRate: sampleRate,
                    gain: gain
                )
            }
        }
        return try audioFromEngine(output, like: audio)
    }

    /// STFT analysis + overlap-add resynthesis. With no `spectrum` handler the
    /// result reproduces `audio` within float rounding; a handler can edit the
    /// bins of every frame (prepared hook for future spectral modules).
    static func processSTFT(
        _ audio: RestorationAudio,
        settings: RestorationSTFTSettings,
        spectrum: RestorationSpectrumHandler? = nil
    ) throws -> RestorationAudio {
        let sampleRate = try engineSampleRate(audio)
        let input = audio.samples.withUnsafeBytes { Data($0) }
        let output = try bridged {
            if let spectrum {
                return try AudioForgeBridge.processSTFTSamples(
                    input,
                    frameCount: UInt64(audio.frameCount),
                    channelCount: UInt32(audio.channelCount),
                    sampleRate: sampleRate,
                    fftSize: UInt32(settings.fftSize),
                    overlap: UInt32(settings.overlap)
                ) { real, imaginary, binCount, channelIndex, frameIndex in
                    spectrum(RestorationSpectrumFrame(
                        real: UnsafeMutableBufferPointer(start: real, count: Int(binCount)),
                        imaginary: UnsafeMutableBufferPointer(start: imaginary, count: Int(binCount)),
                        channelIndex: Int(channelIndex),
                        frameIndex: frameIndex
                    ))
                }
            }
            return try AudioForgeBridge.processSTFTSamples(
                input,
                frameCount: UInt64(audio.frameCount),
                channelCount: UInt32(audio.channelCount),
                sampleRate: sampleRate,
                fftSize: UInt32(settings.fftSize),
                overlap: UInt32(settings.overlap),
                spectrumBlock: nil
            )
        }
        return try audioFromEngine(output, like: audio)
    }

    private static func engineSampleRate(_ audio: RestorationAudio) throws -> UInt32 {
        guard let sampleRate = UInt32(exactly: audio.sampleRate) else {
            throw RestorationHistoryError.invalidOperation
        }
        return sampleRate
    }

    /// Maps Bridge NSErrors to typed `RestorationEngineError`s, keeping the code.
    private static func bridged(_ body: () throws -> Data) throws -> Data {
        do {
            return try body()
        } catch let error as NSError where error.domain == AudioForgeBridgeErrorDomain {
            throw RestorationEngineError(code: error.code, message: error.localizedDescription)
        }
    }

    private static func audioFromEngine(_ data: Data, like audio: RestorationAudio) throws -> RestorationAudio {
        let samples = data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
        guard let result = RestorationAudio(
            sampleRate: audio.sampleRate, channelCount: audio.channelCount, samples: samples
        ) else {
            throw RestorationHistoryError.processingFailed
        }
        return result
    }
}
