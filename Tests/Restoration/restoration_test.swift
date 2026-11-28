import AVFoundation
import Foundation

@main
@MainActor
enum RestorationTests {
    static func main() async throws {
        try testAudioValidation()
        try testGainOperationValidation()
        try testPreviewApproveDiscardKeepsOriginal()
        try testUndoRedoReplayExactSamples()
        try testInvalidOperationsLeaveHistoryUnchanged()
        try testProcessorFormatChangeIsRejected()
        try testPreviewSchedulesInMemoryBuffers()
        try testSwitchingSourceKeepsPositionAndIgnoresStaleCompletion()
        try testPreviewOutputFailureStopsPlayback()
        try testBoundedLoaderLeavesSourceBytesUnchanged()
        try testSTFTSettingsValidation()
        try testSTFTIdentityThroughEngineIsNonDestructive()
        try testSTFTSpectrumHandlerReachesEngine()
        try testEngineErrorsPropagateWithoutChangingHistory()
        try testLowPassSerialization()
        try testLowPassReplayThroughEngine()
        try testLowPassPreviewKeepsOriginalAvailableForAB()
        try testLowPassErrorLeavesHistoryUnchanged()
        try testWebDemoCommandsUseNativeHistory()
        try testWebSpectrogramSerializesNativeBins()
        try await testWebNativeImport()
        try testChannelWaveforms()
        print("RestorationTests passed")
    }

    // MARK: Model

    private static func testAudioValidation() throws {
        expect(RestorationAudio(sampleRate: 48_000, channelCount: 2, samples: [0, 0, 0.5, -0.5]) != nil,
               "valid stereo audio should be accepted")
        expect(RestorationAudio(sampleRate: 48_000, channelCount: 2, samples: [0, 0, 0.5]) == nil,
               "sample count must be a multiple of the channel count")
        expect(RestorationAudio(sampleRate: 48_000, channelCount: 0, samples: []) == nil,
               "zero channels must be rejected")
        expect(RestorationAudio(sampleRate: 4_000, channelCount: 1, samples: [0]) == nil,
               "sample rates below 8 kHz must be rejected")
        expect(RestorationAudio(sampleRate: 48_000, channelCount: 1, samples: [.nan]) == nil,
               "non-finite samples must be rejected")
        expect(RestorationAudio(sampleRate: 48_000, channelCount: 2, samples: [0, 0, 0.5, -0.5])?.frameCount == 2,
               "frame count is samples divided by channels")
    }

    private static func testGainOperationValidation() throws {
        expect(RestorationOperation.gain(decibels: 0).linearGain == 1, "0 dB must be unity gain")
        expect(abs((RestorationOperation.gain(decibels: -6.020_6).linearGain ?? 0) - 0.5) < 1e-4,
               "-6.02 dB must be close to half amplitude")
        expect(RestorationOperation.gain(decibels: .nan).linearGain == nil, "NaN gain must be invalid")
        expect(RestorationOperation.gain(decibels: 30).linearGain == nil, "gain above the bounded range must be invalid")
        expect(RestorationOperation.gain(decibels: -90).linearGain == nil, "gain below the bounded range must be invalid")
    }

    private static func testPreviewApproveDiscardKeepsOriginal() throws {
        let original = stereo([0.5, -0.25, 1, 0, -1, 0.75])
        var history = RestorationHistory(original: original)
        expect(history.current == original && history.steps.isEmpty && history.pending == nil,
               "a new history starts at Original with no steps")
        expect(history.processedAudio == original, "without steps the processed audio equals Original")

        let half = RestorationOperation.gain(decibels: -6)
        try history.preview(half, using: scale)
        expect(history.pending?.operation == half, "preview records the pending operation")
        expect(history.pending?.audio.samples == original.samples.map { $0 * half.linearGain! },
               "pending audio is the processed candidate")
        expect(history.current == original && history.steps.isEmpty,
               "preview must not change the approved state")
        expect(history.processedAudio == history.pending?.audio, "audition uses the pending candidate")

        history.discardPending()
        expect(history.pending == nil && history.current == original && history.steps.isEmpty,
               "discard drops only the pending candidate")

        try history.preview(half, using: scale)
        try history.approvePending()
        expect(history.steps == [half] && history.pending == nil, "approve appends one ordered step")
        expect(history.current.samples == original.samples.map { $0 * half.linearGain! },
               "approved current audio matches the previewed candidate")
        expect(history.original == original, "Original must never change")
        expect(!history.canRedo && history.canUndo, "approve enables undo and leaves redo empty")
    }

    private static func testUndoRedoReplayExactSamples() throws {
        let original = stereo([0.5, -0.25, 1, 0])
        var history = RestorationHistory(original: original)
        let first = RestorationOperation.gain(decibels: -6)
        let second = RestorationOperation.gain(decibels: 3)
        try history.preview(first, using: scale)
        try history.approvePending()
        let afterFirst = history.current
        try history.preview(second, using: scale)
        try history.approvePending()
        let afterSecond = history.current
        expect(history.steps == [first, second], "steps keep approval order")

        try history.preview(.gain(decibels: -12), using: scale)
        try history.undo(using: scale)
        expect(history.pending == nil, "undo discards a pending candidate")
        expect(history.current == afterFirst && history.steps == [first],
               "undo restores the exact previous approved samples")
        try history.undo(using: scale)
        expect(history.current == original && history.steps.isEmpty && !history.canUndo,
               "undo to Original restores the exact original samples")
        try history.redo(using: scale)
        try history.redo(using: scale)
        expect(history.current == afterSecond && history.steps == [first, second] && !history.canRedo,
               "redo reapplies the undone steps in order")

        try history.undo(using: scale)
        try history.preview(.gain(decibels: 1), using: scale)
        try history.approvePending()
        expect(!history.canRedo && history.steps == [first, .gain(decibels: 1)],
               "approving a new step clears the redo stack")

        var empty = RestorationHistory(original: original)
        expectThrows(try empty.undo(using: scale), .nothingToUndo, "undo at Original must fail")
        expectThrows(try empty.redo(using: scale), .nothingToRedo, "redo without undone steps must fail")
        expectThrows(try empty.approvePending(), .noPendingPreview, "approve without preview must fail")
    }

    private static func testInvalidOperationsLeaveHistoryUnchanged() throws {
        let original = stereo([0.5, -0.25])
        var history = RestorationHistory(original: original)
        try history.preview(.gain(decibels: -6), using: scale)
        let before = history
        expectThrows(try history.preview(.gain(decibels: .infinity), using: scale), .invalidOperation,
                     "infinite gain must be rejected")
        expectThrows(try history.preview(.gain(decibels: 40), using: scale), .invalidOperation,
                     "out-of-range gain must be rejected")
        expect(history == before, "a rejected preview must leave the history unchanged")
    }

    private static func testProcessorFormatChangeIsRejected() throws {
        let original = stereo([0.5, -0.25, 1, 0])
        var history = RestorationHistory(original: original)
        let truncating: RestorationProcessor = { audio, _ in
            RestorationAudio(sampleRate: audio.sampleRate, channelCount: audio.channelCount,
                             samples: Array(audio.samples.prefix(2)))!
        }
        expectThrows(try history.preview(.gain(decibels: 1), using: truncating), .formatChanged,
                     "a processor that changes duration must be rejected")
        let failing: RestorationProcessor = { _, _ in throw TestFailure.simulated }
        expectThrows(try history.preview(.gain(decibels: 1), using: failing), .processingFailed,
                     "processor errors must surface as processing failures")
        expect(history.pending == nil && history.current == original, "failed previews leave no candidate")
    }

    // MARK: Preview

    private static func testPreviewSchedulesInMemoryBuffers() throws {
        var history = RestorationHistory(original: stereo([0.5, -0.5, 0.25, -0.25, 1, -1]))
        try history.preview(.gain(decibels: -6), using: scale)
        let output = RecordingPreviewOutput()
        let controller = RestorationPreviewController(output: output)

        controller.play(.processed, history: history)
        expect(controller.isPlaying && controller.source == .processed, "processed preview should start")
        expect(output.buffers.count == 1, "play schedules exactly one in-memory buffer")
        expect(output.buffers[0].left == history.processedAudio.channel(0) &&
               output.buffers[0].right == history.processedAudio.channel(1),
               "processed preview schedules the pending processed samples per channel")
        expect(output.buffers[0].sampleRate == 48_000, "scheduled buffer keeps the source sample rate")

        controller.switchSource(to: .original, history: history)
        expect(output.buffers.last?.left == history.original.channel(0),
               "original preview schedules the untouched Original samples")
        expect(output.buffers.last?.left != output.buffers[0].left,
               "Original and Processed buffers must differ after gain")

        output.buffers.last?.complete()
        expect(!controller.isPlaying && controller.positionFrame == 3,
               "natural completion stops at the buffer end")
        controller.play(.original, history: history)
        expect(output.buffers.last?.left == history.original.channel(0),
               "play at the end restarts from frame zero")
    }

    private static func testSwitchingSourceKeepsPositionAndIgnoresStaleCompletion() throws {
        let samples = (0..<8).flatMap { [Float($0) / 10, -Float($0) / 10] }
        var history = RestorationHistory(original: stereo(samples))
        try history.preview(.gain(decibels: -6), using: scale)
        let output = RecordingPreviewOutput()
        let controller = RestorationPreviewController(output: output)

        controller.play(.original, history: history)
        output.elapsedTime = 3.0 / 48_000
        controller.switchSource(to: .processed, history: history)
        expect(controller.isPlaying && controller.source == .processed, "switching keeps playback running")
        expect(output.buffers.count == 2 && output.buffers[1].left == Array(history.processedAudio.channel(0).dropFirst(3)),
               "switching restarts the other buffer at the same frame")

        output.buffers[0].complete()
        expect(controller.isPlaying, "a stale completion must not stop newer playback")

        output.elapsedTime = 2.0 / 48_000
        controller.stop()
        expect(!controller.isPlaying && controller.positionFrame == 5, "stop captures the rendered position")
        controller.switchSource(to: .original, history: history)
        expect(output.buffers.count == 2 && controller.source == .original,
               "switching while stopped selects the source without scheduling audio")
        controller.play(.original, history: history)
        expect(output.buffers.last?.left == Array(history.original.channel(0).dropFirst(5)),
               "play resumes from the stopped position")
    }

    private static func testPreviewOutputFailureStopsPlayback() throws {
        let history = RestorationHistory(original: stereo([0.5, -0.5]))
        let output = RecordingPreviewOutput()
        output.startError = TestFailure.simulated
        let controller = RestorationPreviewController(output: output)
        controller.play(.processed, history: history)
        expect(!controller.isPlaying && output.buffers.isEmpty && controller.errorMessage != nil,
               "output start failure must not schedule audio and must surface an error")
        output.startError = nil
        controller.play(.processed, history: history)
        expect(controller.isPlaying && controller.errorMessage == nil, "a successful retry clears the error")
        output.onConfigurationChange?()
        expect(!controller.isPlaying && controller.errorMessage != nil, "device changes stop preview")
    }

    // MARK: Loader

    private static func testBoundedLoaderLeavesSourceBytesUnchanged() throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioForgeRestorationTests-\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        try writeConstantWave(to: url, frames: 9_600, value: 16_384)
        let before = try Data(contentsOf: url)

        let audio = try RestorationAudio.loadBounded(from: url, maximumSeconds: 0.1)
        expect(audio.frameCount == 4_800 && audio.channelCount == 1 && audio.sampleRate == 48_000,
               "loader reads only the bounded duration")
        expect(audio.samples.allSatisfy { abs($0 - 0.5) < 1e-6 }, "loader converts PCM to normalized float")
        let after = try Data(contentsOf: url)
        expect(after == before, "loading must leave every source byte unchanged")
    }

    // MARK: STFT through Bridge/Engine

    private static func testSTFTSettingsValidation() throws {
        let valid = RestorationSTFTSettings(fftSize: 2048, overlap: 4)
        expect(valid?.fftSize == 2048 && valid?.overlap == 4, "2048-point FFT with 4x overlap is valid")
        expect(RestorationSTFTSettings(fftSize: 16, overlap: 16) != nil, "minimum FFT with 16x overlap is valid")
        expect(RestorationSTFTSettings(fftSize: 16_384, overlap: 8) != nil, "maximum FFT is valid")
        for (fft, overlap) in [(1000, 4), (8, 4), (32_768, 4), (1024, 0), (1024, 2), (1024, 3), (1024, 32), (-1024, 4)] {
            expect(RestorationSTFTSettings(fftSize: fft, overlap: overlap) == nil,
                   "FFT \(fft) with overlap \(overlap) must be rejected")
        }
        expect(RestorationSTFTSettings(fftSize: 1024, overlap: 8)?.hopSize == 128, "hop is fftSize / overlap")
        let operation = RestorationOperation.stft(valid!)
        expect(operation.isValid && !operation.title.isEmpty, "STFT operation is valid and titled")
        expect(RestorationOperation.gain(decibels: .nan).isValid == false, "invalid gain stays invalid")
    }

    private static func testSTFTIdentityThroughEngineIsNonDestructive() throws {
        let original = synthesizedStereo(frames: 4_800)
        var history = RestorationHistory(original: original)
        let identity = RestorationOperation.stft(RestorationSTFTSettings(fftSize: 1024, overlap: 4)!)
        let process = RestorationEngineProcessor.process

        try history.preview(identity, using: process)
        guard let candidate = history.pending?.audio else { fatalError("STFT preview must create a candidate") }
        expect(candidate.hasSameFormat(as: original), "STFT keeps sample rate, channels and length")
        expect(maxDifference(candidate, original) <= 2e-5, "STFT identity reconstructs within 2e-5")
        expect(history.current == original && history.steps.isEmpty, "STFT preview leaves the approved state")

        try history.approvePending()
        let afterSTFT = history.current
        try history.preview(.gain(decibels: -6), using: process)
        try history.approvePending()
        let afterGain = history.current
        expect(history.steps == [identity, .gain(decibels: -6)], "STFT and Gain steps are ordered")

        try history.undo(using: process)
        expect(history.current == afterSTFT, "undo replays STFT from Original to the exact same samples")
        try history.undo(using: process)
        expect(history.current == original, "undo to Original restores the exact source samples")
        try history.redo(using: process)
        try history.redo(using: process)
        expect(history.current == afterGain, "redo replays STFT then Gain exactly")
        expect(history.original == original, "Original is never altered by STFT")
    }

    private static func testSTFTSpectrumHandlerReachesEngine() throws {
        // Left: 375 Hz, right: 6 kHz. Removing bins above ~2 kHz must keep the
        // left tone and silence the right one, proving the handler edits real bins.
        let frames = 9_600
        var samples = [Float](repeating: 0, count: frames * 2)
        for frame in 0..<frames {
            let t = Double(frame) / 48_000
            samples[frame * 2] = Float(0.5 * sin(2 * .pi * 375 * t))
            samples[frame * 2 + 1] = Float(0.3 * sin(2 * .pi * 6_000 * t))
        }
        let audio = RestorationAudio(sampleRate: 48_000, channelCount: 2, samples: samples)!
        var calls = 0
        let result = try RestorationEngineProcessor.processSTFT(
            audio, settings: RestorationSTFTSettings(fftSize: 1024, overlap: 4)!
        ) { frame in
            calls += 1
            expect(frame.real.count == 513 && frame.imaginary.count == 513, "handler sees N/2+1 bins")
            expect((0..<2).contains(frame.channelIndex), "handler channel index is in range")
            for bin in 43..<frame.real.count {
                frame.real[bin] = 0
                frame.imaginary[bin] = 0
            }
            return true
        }
        expect(calls > 0, "spectrum handler must run")
        var leftResidual: Float = 0
        var rightResidual: Float = 0
        for frame in 1024..<(frames - 1024) {
            leftResidual = max(leftResidual, abs(result.samples[frame * 2] - samples[frame * 2]))
            rightResidual = max(rightResidual, abs(result.samples[frame * 2 + 1]))
        }
        expect(leftResidual <= 1e-3 && rightResidual <= 1e-3,
               "low-pass handler keeps 375 Hz and removes 6 kHz (\(leftResidual), \(rightResidual))")
        expect(audio.samples == samples, "spectral processing leaves its input unchanged")
    }

    private static func testEngineErrorsPropagateWithoutChangingHistory() throws {
        let original = synthesizedStereo(frames: 2_048)
        let settings = RestorationSTFTSettings(fftSize: 256, overlap: 4)!
        do {
            _ = try RestorationEngineProcessor.processSTFT(original, settings: settings) { _ in false }
            fatalError("an aborting spectrum handler must throw")
        } catch let error as RestorationEngineError {
            expect(error.code == AudioForgeBridgeErrorCode.spectralOperationFailed.rawValue,
                   "handler abort surfaces the Bridge spectral-failure code (got \(error.code))")
            expect(!error.message.isEmpty, "engine errors carry a description")
        }

        var history = RestorationHistory(original: original)
        try history.preview(.gain(decibels: -3), using: RestorationEngineProcessor.process)
        let before = history
        let aborting: RestorationProcessor = { audio, _ in
            try RestorationEngineProcessor.processSTFT(audio, settings: settings) { _ in false }
        }
        do {
            try history.preview(.stft(settings), using: aborting)
            fatalError("a failing engine preview must throw")
        } catch let RestorationHistoryError.engine(error) {
            expect(error.code == AudioForgeBridgeErrorCode.spectralOperationFailed.rawValue,
                   "history keeps the underlying engine error code")
        }
        expect(history == before, "a failed engine preview leaves history, pending and Original unchanged")
    }

    // MARK: Replayable spectral low-pass

    private static func testLowPassSerialization() throws {
        let framing = RestorationSTFTSettings(fftSize: 1024, overlap: 4)!
        for cutoff in [0.0, -1, .infinity, .nan] {
            expect(RestorationLowPassSettings(framing: framing, cutoffHz: cutoff) == nil,
                   "low-pass settings reject invalid cutoff")
        }
        let operation = RestorationOperation.lowPass(settings: RestorationLowPassSettings(
            framing: framing, cutoffHz: 2_000
        )!)
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let roundTrip = try decoder.decode(RestorationOperation.self, from: encoder.encode(operation))
        expect(roundTrip == operation && roundTrip.isValid && !roundTrip.title.isEmpty,
               "serialized low-pass preserves cutoff, FFT size and overlap")

        for (fft, overlap, cutoff) in [(1000, 4, 2000), (1024, 2, 2000), (1024, 4, 0)] {
            let invalid = """
                {"lowPass":{"settings":{"framing":{"fftSize":\(fft),"overlap":\(overlap)},"cutoffHz":\(cutoff)}}}
                """
            do {
                _ = try decoder.decode(RestorationOperation.self, from: Data(invalid.utf8))
                fatalError("invalid serialized low-pass must be rejected")
            } catch is DecodingError {
                // Decoding validates the same rules as direct construction.
            }
        }
    }

    private static func testLowPassReplayThroughEngine() throws {
        let rate = 48_000.0
        let frames = 4_096
        let fftSize = 1024
        var samples: [Float] = []
        for frame in 0..<frames {
            let time = Double(frame) / rate
            samples.append(Float(0.5 * sin(2 * .pi * 375 * time)))
            samples.append(Float(0.3 * sin(2 * .pi * 6_000 * time)))
        }
        let original = stereo(samples)
        let framing = RestorationSTFTSettings(fftSize: fftSize, overlap: 4)!
        let originalOperation = RestorationOperation.lowPass(settings: RestorationLowPassSettings(
            framing: framing, cutoffHz: 2_000
        )!)
        let operation = try JSONDecoder().decode(
            RestorationOperation.self, from: JSONEncoder().encode(originalOperation)
        )
        let process = RestorationEngineProcessor.process
        var history = RestorationHistory(original: original)
        let before = history
        try history.preview(operation, using: process)
        guard let candidate = history.pending?.audio else { fatalError("missing low-pass preview") }
        expect(candidate.hasSameFormat(as: original), "low-pass preserves the audio format and length")
        expect(history.steps.isEmpty && sameSampleBits(history.current, original),
               "low-pass preview leaves the approved state unchanged")
        var passBandError: Float = 0
        var stopBandPeak: Float = 0
        for frame in fftSize..<(frames - fftSize) {
            passBandError = max(passBandError, abs(candidate.samples[2 * frame] - samples[2 * frame]))
            stopBandPeak = max(stopBandPeak, abs(candidate.samples[2 * frame + 1]))
        }
        expect(passBandError <= 1e-3 && stopBandPeak <= 1e-3,
               "low-pass keeps 375 Hz and suppresses 6 kHz (\(passBandError), \(stopBandPeak))")

        history.discardPending()
        expect(history == before, "discard leaves the approved state untouched")
        try history.preview(operation, using: process)
        try history.approvePending()
        let filtered = history.current
        expect(sameSampleBits(filtered, candidate) && history.steps == [operation],
               "approval stores the serialized parameters and the candidate samples")

        let gain = RestorationOperation.gain(decibels: -6)
        try history.preview(gain, using: process)
        try history.approvePending()
        let filteredThenGained = history.current
        try history.undo(using: process)
        expect(sameSampleBits(history.current, filtered), "undo replays the low-pass bit-identically")
        try history.undo(using: process)
        expect(sameSampleBits(history.current, original), "undo restores the Original bit patterns")
        try history.redo(using: process)
        expect(sameSampleBits(history.current, filtered), "redo reproduces the low-pass bit-identically")
        try history.redo(using: process)
        expect(sameSampleBits(history.current, filteredThenGained) && history.steps == [operation, gain],
               "redo reproduces the entire chain bit-identically in order")
        expect(sameSampleBits(history.original, original), "original sample bits were never changed")
    }

    private static func testLowPassPreviewKeepsOriginalAvailableForAB() throws {
        let original = synthesizedStereo(frames: 2_048)
        let process = RestorationEngineProcessor.process
        var history = RestorationHistory(original: original)
        let framing = RestorationSTFTSettings(fftSize: 256, overlap: 4)!
        let settings = RestorationLowPassSettings(framing: framing, cutoffHz: 2_000)!
        try history.preview(.lowPass(settings: settings), using: process)

        let output = RecordingPreviewOutput()
        let controller = RestorationPreviewController(output: output)
        controller.play(.original, history: history)
        expect(output.buffers.last?.right == original.channel(1),
               "Original plays the unfiltered samples during a pending low-pass preview")

        output.elapsedTime = 32.0 / original.sampleRate
        controller.switchSource(to: .processed, history: history)
        let processed = Array(history.processedAudio.channel(1).dropFirst(32))
        let originalTail = Array(original.channel(1).dropFirst(32))
        expect(controller.positionFrame == 32 && output.buffers.last?.right == processed &&
               processed != originalTail, "Processed plays the low-pass candidate at the same position")

        history.discardPending()
        controller.switchSource(to: .processed, history: history)
        expect(controller.positionFrame == 32 && output.buffers.last?.right == originalTail,
               "discard resumes the approved audio at the same position")
        expect(history.steps.isEmpty && sameSampleBits(history.original, original),
               "audition and discard leave history and Original unchanged")
    }

    private static func testLowPassErrorLeavesHistoryUnchanged() throws {
        let original = synthesizedStereo(frames: 2_048)
        let process = RestorationEngineProcessor.process
        var history = RestorationHistory(original: original)
        try history.preview(.gain(decibels: -3), using: process)
        let before = history
        let framing = RestorationSTFTSettings(fftSize: 256, overlap: 4)!
        let settings = RestorationLowPassSettings(framing: framing, cutoffHz: original.sampleRate / 2)!
        do {
            try history.preview(.lowPass(settings: settings), using: process)
            fatalError("a Nyquist cutoff must fail in the Bridge")
        } catch let RestorationHistoryError.engine(error) {
            expect(error.code == AudioForgeBridgeErrorCode.invalidArgument.rawValue && !error.message.isEmpty,
                   "history preserves the invalid-argument Bridge error")
        }
        expect(history == before && sameSampleBits(history.original, original),
               "failed low-pass keeps Original, approved state and the previous pending preview")
    }

    private static func sameSampleBits(_ a: RestorationAudio, _ b: RestorationAudio) -> Bool {
        a.hasSameFormat(as: b) && a.samples.map(\.bitPattern) == b.samples.map(\.bitPattern)
    }

    private static func testWebDemoCommandsUseNativeHistory() throws {
        let output = RecordingPreviewOutput()
        let session = RestorationWebSession(preview: RestorationPreviewController(output: output))
        let original = session.history.original

        func send(_ json: String) throws -> RestorationWebSnapshot {
            let request = try RestorationWebRequest.decode(json)
            let snapshot = session.apply(request)
            return try JSONDecoder().decode(RestorationWebSnapshot.self, from: JSONEncoder().encode(snapshot))
        }

        for invalid in [
            #"{"version":2,"action":"state"}"#,
            #"{"version":1,"action":"openFile"}"#,
            #"{"version":1,"action":"previewLowPass","cutoffHz":0,"fftSize":1024,"overlap":4}"#,
            #"{"version":1,"action":"state","source":"original"}"#,
        ] {
            do {
                _ = try RestorationWebRequest.decode(invalid)
                fatalError("invalid web commands must fail at the seam")
            } catch {}
        }

        let preview = try send(#"{"version":1,"action":"previewLowPass","cutoffHz":2000,"fftSize":1024,"overlap":4}"#)
        expect(preview.pending != nil && preview.steps.isEmpty && preview.error == nil,
               "low-pass preview must create a real native pending step")
        let filtered = session.history.processedAudio
        expect(!sameSampleBits(filtered, original), "the synthetic input must exercise spectral processing")
        let approve = try send(#"{"version":1,"action":"approve"}"#)
        expect(approve.steps.first == preview.pending && approve.pending == nil,
               "the approved serialized settings match the pending settings")

        _ = try send(#"{"version":1,"action":"undo"}"#)
        expect(sameSampleBits(session.history.current, original), "undo restores Original bit-identically")
        _ = try send(#"{"version":1,"action":"redo"}"#)
        expect(sameSampleBits(session.history.current, filtered), "redo replays the filter bit-identically")
        let failed = try send(#"{"version":1,"action":"previewLowPass","cutoffHz":24000,"fftSize":1024,"overlap":4}"#)
        expect(failed.error?.engineCode == AudioForgeBridgeErrorCode.invalidArgument.rawValue &&
               failed.steps == approve.steps && failed.pending == nil,
               "the bridge returns the engine error and preserves the approved history")
        _ = try send(#"{"version":1,"action":"setSource","source":"original"}"#)
        _ = try send(#"{"version":1,"action":"play"}"#)
        expect(output.buffers.last?.right == original.channel(1) && sameSampleBits(session.history.original, original),
               "web playback uses the native Original buffer")
    }

    private static func testWebSpectrogramSerializesNativeBins() throws {
        let session = RestorationWebSession(preview: RestorationPreviewController(output: RecordingPreviewOutput()))
        let original = session.history.original
        let initial = session.apply(.state)
        expect(initial.spectrum == nil, "transport polling never includes spectrum bytes")
        let response = session.apply(try RestorationWebRequest.decode(#"{"version":1,"action":"spectrum"}"#))
        let decoded = try JSONDecoder().decode(RestorationWebSnapshot.self, from: JSONEncoder().encode(response))
        guard let spectrum = decoded.spectrum else { fatalError("missing STFT payload") }
        let bins = spectrum.fftSize / 2 + 1
        let settings = RestorationSTFTSettings(fftSize: spectrum.fftSize, overlap: spectrum.fftSize / spectrum.hopSize)!
        var frames = Array(repeating: 0, count: original.channelCount)
        _ = try RestorationEngineProcessor.processSTFT(original, settings: settings) { frame in
            let channel = frame.channelIndex
            expect(frame.frameIndex == UInt64(frames[channel]), "frame order must match the native callback")
            let start = frames[channel] * bins * 8
            let bytes = spectrum.channels[channel]
            for bin in 0..<bins {
                let real = Array(bytes[(start + bin * 8)..<(start + bin * 8 + 4)])
                let imaginary = Array(bytes[(start + bin * 8 + 4)..<(start + bin * 8 + 8)])
                var expectedReal = frame.real[bin].bitPattern.littleEndian
                var expectedImaginary = frame.imaginary[bin].bitPattern.littleEndian
                expect(real == withUnsafeBytes(of: &expectedReal) { Array($0) } &&
                       imaginary == withUnsafeBytes(of: &expectedImaginary) { Array($0) },
                       "the bridge preserves every real and imaginary component exactly")
            }
            frames[channel] += 1
            return true
        }
        expect(frames == Array(repeating: spectrum.frameCount, count: original.channelCount) &&
               spectrum.channels.allSatisfy { $0.count == spectrum.frameCount * bins * 8 },
               "all frames and channels arrive without cropping")
        expect(spectrum.sourceFrameCount == original.frameCount && spectrum.sampleRate == original.sampleRate &&
               spectrum.firstFrameStart == spectrum.hopSize - spectrum.fftSize,
               "frame geometry describes the native window padding and audio")
        expect(!spectrum.waveform.isEmpty && spectrum.waveform.contains { $0 > 0 },
               "the waveform envelope comes from non-zero native audio samples")

        let request = try RestorationWebRequest.decode(
            #"{"version":1,"action":"previewLowPass","cutoffHz":2000,"fftSize":1024,"overlap":4}"#
        )
        let pending = session.apply(request)
        expect(pending.spectrumRevision != decoded.spectrumRevision && pending.spectrum == nil,
               "an audio edit invalidates the view without attaching spectral bytes")
        let processed = session.apply(.spectrum)
        expect(processed.spectrum?.channels != spectrum.channels, "Processed shows the filtered input")
        let selected = session.apply(.setSource(.original))
        expect(selected.spectrumRevision != processed.spectrumRevision &&
               session.apply(.spectrum).spectrum?.channels == spectrum.channels &&
               sameSampleBits(session.history.original, original),
               "returning to Original restores the exact spectral data without changing audio")
    }

    private static func testWebNativeImport() async throws {
        let session = RestorationWebSession(preview: RestorationPreviewController(output: RecordingPreviewOutput()))
        let original = session.history.original
        let initial = session.apply(.state)
        let cancelled = await session.importSelected(nil)
        expect(cancelled.spectrumRevision == initial.spectrumRevision && sameSampleBits(original, session.history.original),
               "cancel must leave session unchanged")
        for json in [#"{"version":1,"action":"importAudio","path":"/forbidden"}"#,
                     #"{"version":1,"action":"importAudio","url":"file:///forbidden"}"#] {
            do { _ = try RestorationWebRequest.decode(json); fatalError("web paths must be rejected") } catch {}
        }
        _ = try RestorationWebRequest.decode(#"{"version":1,"action":"importAudio"}"#)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("synthetic.wav")
        try writeConstantWave(to: url, frames: 48_000 * 61, value: 8192)
        let before = try Data(contentsOf: url)
        let failure = await session.importSelected(directory.appendingPathComponent("missing.wav"))
        expect(failure.error != nil && sameSampleBits(original, session.history.original) &&
               failure.spectrumRevision == initial.spectrumRevision, "failed load preserves Original and revision")
        let settings = RestorationLowPassSettings(framing: RestorationSTFTSettings(fftSize: 1024, overlap: 4)!, cutoffHz: 2000)!
        _ = session.apply(.previewLowPass(settings)); _ = session.apply(.approve)
        let imported = await session.importSelected(url)
        expect(imported.error == nil && imported.fileName == "synthetic.wav" && imported.fileFormat == "WAV",
               "native basename and format are reported")
        expect(imported.durationSeconds == 60 && imported.importLimitSeconds == 60 && imported.sourceDurationSeconds == 61,
               "first sixty seconds are explicitly disclosed, not the whole file")
        expect(imported.steps.isEmpty && imported.pending == nil && !imported.canUndo && !imported.canRedo &&
               imported.source == .original && !imported.isPlaying && imported.spectrumRevision > initial.spectrumRevision,
               "successful import resets history, playback, source and spectrum")
        let after = try Data(contentsOf: url)
        expect(before == after, "native import never changes source bytes")
        let stable = session.history.original
        _ = await session.importSelected(nil)
        _ = await session.importSelected(directory.appendingPathComponent("missing.flac"))
        expect(sameSampleBits(stable, session.history.original), "cancel and failure preserve imported Original")

        // Use the locally installed FLAC encoder, never personal media or downloads.
        let flac = directory.appendingPathComponent("synthetic.flac")
        let encoder = Process()
        encoder.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        encoder.arguments = ["flac", "--silent", "--force", "-o", flac.path, url.path]
        try encoder.run(); encoder.waitUntilExit()
        expect(encoder.terminationStatus == 0, "local FLAC fixture encoding must succeed")
        let flacBefore = try Data(contentsOf: flac)
        let flacState = await session.importSelected(flac)
        expect(flacState.error == nil && flacState.fileFormat == "FLAC" && flacState.durationSeconds == 60 &&
               sameSampleBits(stable, session.history.original), "existing native loader decodes bounded FLAC exactly")
        let flacAfter = try Data(contentsOf: flac)
        expect(flacBefore == flacAfter, "FLAC import is read-only")
    }

    private static func testChannelWaveforms() throws {
        let audio = RestorationAudio(sampleRate: 48_000, channelCount: 2,
                                     samples: Array(repeating: [Float(0.5), Float(-0.125)], count: 1024).flatMap { $0 })!
        let spectrum = try RestorationWebSpectrum.capture(audio)
        expect(spectrum.channelWaveforms.count == 2 && spectrum.channelWaveforms[0].allSatisfy { $0 == 0.5 } &&
               spectrum.channelWaveforms[1].allSatisfy { $0 == 0.125 }, "envelopes use actual independent channel amplitudes")
        expect(spectrum.channelWaveforms.allSatisfy { $0.count == spectrum.waveform.count }, "all envelopes share geometry")
    }

    // MARK: Helpers

    private static func synthesizedStereo(frames: Int) -> RestorationAudio {
        var samples = [Float](repeating: 0, count: frames * 2)
        var state: UInt32 = 0x2468ACE
        for frame in 0..<frames {
            let t = Double(frame) / 48_000
            state = state &* 1_664_525 &+ 1_013_904_223
            let noise = (Float(state >> 8) / 16_777_216 - 0.5) * 0.05
            samples[frame * 2] = Float(0.4 * sin(2 * .pi * 220 * t)) + noise
            samples[frame * 2 + 1] = Float(0.3 * sin(2 * .pi * 3_300 * t)) - noise
        }
        return RestorationAudio(sampleRate: 48_000, channelCount: 2, samples: samples)!
    }

    private static func maxDifference(_ a: RestorationAudio, _ b: RestorationAudio) -> Float {
        zip(a.samples, b.samples).reduce(0) { max($0, abs($1.0 - $1.1)) }
    }

    private static let scale: RestorationProcessor = { audio, operation in
        guard let gain = operation.linearGain else { throw TestFailure.simulated }
        return RestorationAudio(sampleRate: audio.sampleRate, channelCount: audio.channelCount,
                                samples: audio.samples.map { $0 * gain })!
    }

    private static func stereo(_ samples: [Float]) -> RestorationAudio {
        RestorationAudio(sampleRate: 48_000, channelCount: 2, samples: samples)!
    }

    private static func writeConstantWave(to url: URL, frames: UInt32, value: Int16) throws {
        let dataSize = frames * 2
        var wave = Data()
        wave.append(contentsOf: Array("RIFF".utf8))
        wave.appendLE(dataSize + 36)
        wave.append(contentsOf: Array("WAVEfmt ".utf8))
        wave.appendLE(UInt32(16))
        wave.appendLE(UInt16(1))
        wave.appendLE(UInt16(1))
        wave.appendLE(UInt32(48_000))
        wave.appendLE(UInt32(96_000))
        wave.appendLE(UInt16(2))
        wave.appendLE(UInt16(16))
        wave.append(contentsOf: Array("data".utf8))
        wave.appendLE(dataSize)
        for _ in 0..<frames { wave.appendLE(value) }
        try wave.write(to: url)
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else { fatalError(message) }
    }

    private static func expectThrows(
        _ body: @autoclosure () throws -> Void,
        _ expected: RestorationHistoryError,
        _ message: String
    ) {
        do {
            try body()
            fatalError(message)
        } catch let error as RestorationHistoryError {
            guard error == expected else { fatalError("\(message) (got \(error))") }
        } catch {
            fatalError("\(message) (unexpected \(error))")
        }
    }
}

private enum TestFailure: Error { case simulated }

private extension RestorationAudio {
    func channel(_ index: Int) -> [Float] {
        stride(from: index, to: samples.count, by: channelCount).map { samples[$0] }
    }
}

@MainActor
private final class RecordingPreviewOutput: RestorationPreviewOutput {
    struct Scheduled {
        let left: [Float]
        let right: [Float]
        let sampleRate: Double
        let complete: @MainActor @Sendable () -> Void
    }

    var onConfigurationChange: (() -> Void)?
    var elapsedTime: Double?
    var startError: Error?
    var buffers: [Scheduled] = []

    func start() throws {
        if let startError { throw startError }
    }

    func schedule(_ buffer: AVAudioPCMBuffer, completion: @escaping @MainActor @Sendable () -> Void) {
        let frames = Int(buffer.frameLength)
        let data = buffer.floatChannelData!
        let channels = Int(buffer.format.channelCount)
        let left = Array(UnsafeBufferPointer(start: data[0], count: frames))
        let right = channels > 1 ? Array(UnsafeBufferPointer(start: data[1], count: frames)) : []
        buffers.append(Scheduled(left: left, right: right, sampleRate: buffer.format.sampleRate, complete: completion))
        elapsedTime = 0
    }

    func stop(shutdown: Bool) {
        elapsedTime = nil
    }
}

private extension Data {
    mutating func appendLE<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { append(contentsOf: $0) }
    }
}
