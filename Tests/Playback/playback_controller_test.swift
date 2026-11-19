import AVFoundation
import Foundation

@main
@MainActor
enum PlaybackControllerTests {
    static func main() throws {
        try testFailedReplacementLoadClearsPreviousSource()
        try testTransportSchedulesSourceFrames()
        try testSelectionAuditionAndCancellationPreserveSource()
        try testEndOfFileStopsPlayback()
        try testOutputFailuresStopPlayback()
        print("PlaybackControllerTests passed")
    }

    private static func testFailedReplacementLoadClearsPreviousSource() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioForgePlaybackTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let validURL = directory.appendingPathComponent("valid.wav")
        try writeTestWaveFile(to: validURL)

        let invalidURL = directory.appendingPathComponent("invalid.wav")
        try Data("not an audio file".utf8).write(to: invalidURL)

        let controller = PlaybackController()
        try controller.load(validURL)
        expect(controller.sourceName == "valid", "valid source should load")
        expect(controller.duration > 0, "valid source duration should be available")

        do {
            try controller.load(invalidURL)
            fatalError("invalid replacement source should fail to load")
        } catch {
            expect(controller.sourceName == nil, "failed replacement must not retain the previous source name")
            expect(controller.duration == 0, "failed replacement must clear the previous duration")
            expect(controller.currentTime == 0, "failed replacement must reset the transport position")
            expect(!controller.isPlaying, "failed replacement must leave playback stopped")
        }
    }

    private static func testTransportSchedulesSourceFrames() throws {
        try withLoadedSource { controller, output, _ in
            controller.seek(to: seconds(240))
            expect(controller.currentTime == seconds(240), "paused seek should update the playhead")
            expect(output.segments.isEmpty && !controller.isPlaying, "paused seek must not schedule audio")

            controller.play()
            expect(output.segments.last?.frames == 240..<2_048, "play must schedule from the seek frame")
            expect(controller.isPlaying, "play should start transport")

            output.elapsedTime = seconds(120)
            controller.pause()
            expect(output.pauseCount == 1 && !controller.isPlaying, "pause should pause output and transport")
            expectPosition(controller, frame: 360, "pause should capture the last rendered position")
            output.segments[0].complete()
            expectPosition(controller, frame: 360, "paused callback must not move the playhead")

            controller.play()
            expect(output.segments.last?.frames == 360..<2_048, "resume should schedule the paused frame")
            controller.seek(to: seconds(960))
            expect(output.segments.last?.frames == 960..<2_048, "active seek must replace audio from the new frame")
            let stops = output.stopCount
            output.segments[1].complete()
            expect(controller.isPlaying && output.stopCount == stops, "old completion must not stop the newer seek")
            expectPosition(controller, frame: 960, "old completion must not move the newer playhead")
        }
    }

    private static func testSelectionAuditionAndCancellationPreserveSource() throws {
        try withLoadedSource { controller, output, url in
            let originalBytes = try Data(contentsOf: url)
            controller.setSelection(start: seconds(480), end: seconds(960))
            controller.auditionSelection()
            expect(output.segments.last?.frames == 480..<960, "audition must schedule only the selected frames")
            expect(controller.isPlaying, "audition should start transport")
            expectPosition(controller, frame: 480, "audition should move the playhead to the selection start")

            output.elapsedTime = seconds(240)
            controller.refreshPosition()
            expectPosition(controller, frame: 720, "selection playhead should follow rendered audio")
            output.elapsedTime = seconds(1_200)
            controller.refreshPosition()
            expectPosition(controller, frame: 960, "audition playhead must not pass the selection end")
            output.segments[0].complete()
            expect(!controller.isPlaying, "selection completion should stop transport")
            expectPosition(controller, frame: 960, "selection completion should end at the selection boundary")
            expect(controller.selectionStart == seconds(480) && controller.selectionEnd == seconds(960),
                   "audition must preserve the selection")

            controller.auditionSelection()
            output.elapsedTime = seconds(120)
            let stops = output.stopCount
            let shutdowns = output.shutdownCount
            controller.cancel()
            expect(!controller.isPlaying && output.stopCount == stops + 1 && output.shutdownCount == shutdowns + 1,
                   "cancel must stop the player and shut down the engine")
            expectPosition(controller, frame: 600, "cancel should capture the last rendered position")
            output.segments[1].complete()
            expectPosition(controller, frame: 600, "cancelled completion must not jump to the selection end")
            controller.play()
            expect(output.segments.last?.frames == 600..<2_048, "play after cancel should start at the last position")
            output.segments[1].complete()
            expect(controller.isPlaying, "cancelled completion must not stop subsequently scheduled playback")
            expectPosition(controller, frame: 600, "cancelled completion must not move subsequently scheduled playback")
            controller.cancel()
            let finalBytes = try Data(contentsOf: url)
            expect(finalBytes == originalBytes, "playback operations must leave every source byte unchanged")
        }
    }

    private static func testEndOfFileStopsPlayback() throws {
        try withLoadedSource { controller, output, _ in
            controller.play()
            let stops = output.stopCount
            output.segments[0].complete()
            expect(!controller.isPlaying && output.stopCount == stops + 1, "natural EOF must stop output")
            expect(controller.currentTime == controller.duration, "natural EOF must park the playhead at duration")

            controller.play()
            expect(output.segments.last?.frames == 0..<2_048 && controller.isPlaying, "play at EOF must restart at zero")
            let seekStops = output.stopCount
            controller.seek(to: controller.duration)
            expect(!controller.isPlaying && output.stopCount == seekStops + 1, "active EOF seek must stop output")
            expect(output.segments.count == 2, "active EOF seek must not schedule a new segment")
            expect(controller.currentTime == controller.duration, "EOF seek must park the playhead at duration")
            controller.play()
            output.segments[1].complete()
            expect(controller.isPlaying && controller.currentTime == 0, "pre-EOF completion must not stop a restart")
        }
    }

    private static func testOutputFailuresStopPlayback() throws {
        try withLoadedSource { controller, output, _ in
            output.startError = TestOutputError.unavailable
            controller.play()
            expect(!controller.isPlaying && output.segments.isEmpty && output.shutdownCount == 2,
                   "output startup failure must shut down the engine without scheduling audio")
            expect(controller.errorMessage == "Audio output is unavailable: Simulated output failure.",
                   "output startup failure must surface the existing error")

            output.startError = nil
            controller.play()
            expect(controller.isPlaying && controller.errorMessage == nil, "explicit Play should clear the error on success")
            output.elapsedTime = seconds(240)
            let stops = output.stopCount
            let shutdowns = output.shutdownCount
            output.onConfigurationChange?()
            expect(!controller.isPlaying && output.stopCount == stops + 1 && output.shutdownCount == shutdowns + 1,
                   "configuration change must stop the player and shut down the engine")
            expect(controller.errorMessage == "The audio device changed or became unavailable. Press Play to reconnect.",
                   "configuration change must surface the existing message")
            output.segments[0].complete()
            expectPosition(controller, frame: 240, "interrupted completion must preserve the last rendered position")
            expect(output.segments.count == 1 && !controller.isPlaying, "device change must not auto-reconnect")
        }
    }

    private static func withLoadedSource(
        _ run: (PlaybackController, RecordingOutput, URL) throws -> Void
    ) throws {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("AudioForgePlaybackTests-\(UUID().uuidString).wav")
        defer { try? FileManager.default.removeItem(at: url) }
        try writeTestWaveFile(to: url)
        let output = RecordingOutput()
        let controller = PlaybackController(output: output)
        try controller.load(url)
        try run(controller, output, url)
    }

    private static func seconds(_ frame: Int) -> Double { Double(frame) / 48_000 }

    private static func expectPosition(_ controller: PlaybackController, frame: Int, _ message: String) {
        expect(abs(controller.currentTime - seconds(frame)) < 1e-12, message)
    }

    private static func writeTestWaveFile(to url: URL) throws {
        let sampleCount: UInt32 = 2_048
        let dataSize = sampleCount * 2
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
        wave.append(Data(repeating: 0, count: Int(dataSize)))
        try wave.write(to: url)
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else { fatalError(message) }
    }
}

private enum TestOutputError: LocalizedError {
    case unavailable

    var errorDescription: String? { "Simulated output failure." }
}

@MainActor
private final class RecordingOutput: PlaybackOutput {
    struct Segment {
        let frames: Range<AVAudioFramePosition>
        let complete: @MainActor @Sendable () -> Void
    }

    var onConfigurationChange: (() -> Void)?
    var elapsedTime: Double?
    var startError: Error?
    private(set) var segments: [Segment] = []
    private(set) var pauseCount = 0
    private(set) var stopCount = 0
    private(set) var shutdownCount = 0

    func start() throws {
        if let startError { throw startError }
    }

    func play(
        _ file: AVAudioFile,
        from start: AVAudioFramePosition,
        count: AVAudioFrameCount,
        completion: @escaping @MainActor @Sendable () -> Void
    ) {
        segments.append(Segment(frames: start..<(start + AVAudioFramePosition(count)), complete: completion))
    }

    func pause() { pauseCount += 1 }

    func stop(shutdown: Bool) {
        stopCount += 1
        if shutdown { shutdownCount += 1 }
        elapsedTime = nil
    }
}

private extension Data {
    mutating func appendLE<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { append(contentsOf: $0) }
    }
}
