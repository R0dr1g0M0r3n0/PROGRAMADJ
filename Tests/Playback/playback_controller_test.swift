import Foundation

@main
@MainActor
enum PlaybackControllerTests {
    static func main() throws {
        try testFailedReplacementLoadClearsPreviousSource()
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

private extension Data {
    mutating func appendLE<T: FixedWidthInteger>(_ value: T) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { append(contentsOf: $0) }
    }
}
