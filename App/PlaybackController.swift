import AVFoundation
import Combine
import Foundation

@MainActor
final class PlaybackController: ObservableObject {
    @Published private(set) var currentTime = 0.0
    @Published private(set) var duration = 0.0
    @Published private(set) var isPlaying = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var sourceName: String?
    @Published private(set) var selectionStart = 0.0
    @Published private(set) var selectionEnd = 0.0

    var sourceFrameCount: UInt64 { timeline?.frameCount ?? 0 }

    private let output: PlaybackOutput
    private var file: AVAudioFile?
    private var timeline: PlaybackTimeline?
    private var scheduledStartFrame: UInt64 = 0
    private var scheduledEndFrame: UInt64 = 0
    private var playbackGeneration: UInt64 = 0
    private var securityScopeURL: URL?

    convenience init() {
        self.init(output: AVFoundationPlaybackOutput())
    }

    init(output: PlaybackOutput) {
        self.output = output
        output.onConfigurationChange = { [weak self] in self?.handleOutputConfigurationChange() }
    }

    deinit {
        if let securityScopeURL {
            securityScopeURL.stopAccessingSecurityScopedResource()
        }
    }

    func load(_ url: URL) throws {
        let accessed = url.startAccessingSecurityScopedResource()
        do {
            let source = try AVAudioFile(forReading: url)
            guard let sourceTimeline = PlaybackTimeline(
                frameCount: UInt64(source.length),
                sampleRate: source.processingFormat.sampleRate
            ) else {
                throw PlaybackError.invalidSource
            }
            cancel()
            releaseSecurityScope()
            file = source
            timeline = sourceTimeline
            duration = sourceTimeline.duration
            currentTime = 0
            selectionStart = 0
            selectionEnd = sourceTimeline.duration
            sourceName = url.deletingPathExtension().lastPathComponent
            errorMessage = nil
            if accessed { securityScopeURL = url }
        } catch {
            if accessed { url.stopAccessingSecurityScopedResource() }
            resetAfterLoadFailure()
            throw error
        }
    }

    func setSelection(start: Double, end: Double) {
        guard let timeline,
              let range = timeline.selection(startSeconds: start, endSeconds: end) else {
            selectionStart = 0
            selectionEnd = 0
            return
        }
        selectionStart = timeline.seconds(at: range.startFrame)
        selectionEnd = timeline.seconds(at: range.endFrame)
    }

    func setSelectionStart(_ start: Double) {
        guard let timeline else { return }
        let minimumGap = 1 / timeline.sampleRate
        setSelection(start: min(max(0, start), max(0, selectionEnd - minimumGap)), end: selectionEnd)
    }

    func setSelectionEnd(_ end: Double) {
        guard let timeline else { return }
        let minimumGap = 1 / timeline.sampleRate
        setSelection(start: selectionStart, end: min(timeline.duration, max(selectionStart + minimumGap, end)))
    }

    func reportLoadFailure(_ error: Error) {
        errorMessage = error.localizedDescription
    }

    func play() {
        guard let timeline, file != nil else { return }
        refreshPosition()
        let start = timeline.frame(at: currentTime) < timeline.frameCount ? currentTime : 0
        guard let range = timeline.fullTrackRange(fromSeconds: start) else { return }
        startPlayback(from: range.startFrame, to: range.endFrame)
    }

    func auditionSelection() {
        guard let timeline,
              let range = timeline.selection(startSeconds: selectionStart, endSeconds: selectionEnd) else {
            errorMessage = PlaybackError.emptySelection.localizedDescription
            return
        }
        currentTime = timeline.seconds(at: range.startFrame)
        startPlayback(from: range.startFrame, to: range.endFrame)
    }

    func pause() {
        refreshPosition()
        playbackGeneration &+= 1
        output.pause()
        isPlaying = false
    }

    func seek(to seconds: Double) {
        guard let timeline else { return }
        let wasPlaying = isPlaying
        let action = timeline.seekAction(at: seconds)
        switch action {
        case let .stopAtEnd(frame):
            currentTime = timeline.seconds(at: frame)
            playbackGeneration &+= 1
            output.stop(shutdown: false)
            isPlaying = false
        case let .schedule(frame):
            currentTime = timeline.seconds(at: frame)
            if wasPlaying {
                startPlayback(from: frame, to: timeline.frameCount)
            }
        }
    }

    func cancel() {
        refreshPosition()
        playbackGeneration &+= 1
        output.stop(shutdown: true)
        isPlaying = false
    }

    func refreshPosition() {
        guard isPlaying, let timeline, let elapsed = output.elapsedTime else { return }
        let position = timeline.seconds(at: scheduledStartFrame) + max(0, elapsed)
        currentTime = min(position, timeline.seconds(at: scheduledEndFrame))
    }

    private func startPlayback(from startFrame: UInt64, to endFrame: UInt64) {
        guard let file, let timeline else { return }
        guard endFrame > startFrame else {
            playbackGeneration &+= 1
            output.stop(shutdown: false)
            currentTime = timeline.seconds(at: endFrame)
            isPlaying = false
            return
        }
        guard let start = AVAudioFramePosition(exactly: startFrame),
              let count = AVAudioFrameCount(exactly: endFrame - startFrame) else {
            errorMessage = PlaybackError.segmentTooLarge.localizedDescription
            isPlaying = false
            return
        }
        do {
            playbackGeneration &+= 1
            let generation = playbackGeneration
            output.stop(shutdown: false)
            try output.start()
            scheduledStartFrame = startFrame
            scheduledEndFrame = endFrame
            currentTime = timeline.seconds(at: startFrame)
            output.play(file, from: start, count: count) { [weak self] in
                guard let self, self.playbackGeneration == generation else { return }
                self.currentTime = timeline.seconds(at: endFrame)
                self.playbackGeneration &+= 1
                self.output.stop(shutdown: false)
                self.isPlaying = false
            }
            isPlaying = true
            errorMessage = nil
        } catch {
            output.stop(shutdown: true)
            isPlaying = false
            errorMessage = "Audio output is unavailable: \(error.localizedDescription)"
        }
    }

    private func handleOutputConfigurationChange() {
        guard isPlaying else { return }
        refreshPosition()
        playbackGeneration &+= 1
        output.stop(shutdown: true)
        isPlaying = false
        errorMessage = "The audio device changed or became unavailable. Press Play to reconnect."
    }

    private func releaseSecurityScope() {
        if let securityScopeURL {
            securityScopeURL.stopAccessingSecurityScopedResource()
            self.securityScopeURL = nil
        }
    }

    private func resetAfterLoadFailure() {
        cancel()
        releaseSecurityScope()
        file = nil
        timeline = nil
        duration = 0
        currentTime = 0
        selectionStart = 0
        selectionEnd = 0
        sourceName = nil
        errorMessage = nil
    }
}

@MainActor
protocol PlaybackOutput: AnyObject {
    var onConfigurationChange: (() -> Void)? { get set }
    var elapsedTime: Double? { get }

    func start() throws
    func play(
        _ file: AVAudioFile,
        from start: AVAudioFramePosition,
        count: AVAudioFrameCount,
        completion: @escaping @MainActor @Sendable () -> Void
    )
    func pause()
    func stop(shutdown: Bool)
}

@MainActor
private final class AVFoundationPlaybackOutput: PlaybackOutput {
    var onConfigurationChange: (() -> Void)?

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var configurationObserver: NSObjectProtocol?

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: nil)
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
        if !engine.isRunning { try engine.start() }
    }

    func play(
        _ file: AVAudioFile,
        from start: AVAudioFramePosition,
        count: AVAudioFrameCount,
        completion: @escaping @MainActor @Sendable () -> Void
    ) {
        player.scheduleSegment(file, startingFrame: start, frameCount: count, at: nil, completionCallbackType: .dataPlayedBack) { _ in
            Task { @MainActor in completion() }
        }
        player.play()
    }

    func pause() { player.pause() }

    func stop(shutdown: Bool) {
        player.stop()
        if shutdown { engine.stop() }
    }
}

private enum PlaybackError: LocalizedError {
    case invalidSource
    case emptySelection
    case segmentTooLarge

    var errorDescription: String? {
        switch self {
        case .invalidSource: "The selected audio file has no playable frames or sample rate."
        case .emptySelection: "Select a non-empty timeline range to audition."
        case .segmentTooLarge: "This playback segment is too large for the audio device. Seek to a shorter segment and try again."
        }
    }
}
