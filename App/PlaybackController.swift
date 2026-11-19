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

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var file: AVAudioFile?
    private var timeline: PlaybackTimeline?
    private var scheduledStartFrame: UInt64 = 0
    private var scheduledEndFrame: UInt64 = 0
    private var playbackGeneration: UInt64 = 0
    private var securityScopeURL: URL?
    private var configurationObserver: NSObjectProtocol?

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: nil)
        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.handleOutputConfigurationChange() }
        }
    }

    deinit {
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
        }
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
        player.pause()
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
            player.stop()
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
        player.stop()
        engine.stop()
        isPlaying = false
    }

    func refreshPosition() {
        guard isPlaying, let timeline,
              let renderTime = player.lastRenderTime,
              let playerTime = player.playerTime(forNodeTime: renderTime),
              playerTime.sampleRate > 0 else { return }
        let elapsed = max(0, Double(playerTime.sampleTime) / playerTime.sampleRate)
        let position = timeline.seconds(at: scheduledStartFrame) + elapsed
        currentTime = min(position, timeline.seconds(at: scheduledEndFrame))
    }

    private func startPlayback(from startFrame: UInt64, to endFrame: UInt64) {
        guard let file, let timeline else { return }
        guard endFrame > startFrame else {
            playbackGeneration &+= 1
            player.stop()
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
            player.stop()
            if !engine.isRunning { try engine.start() }
            scheduledStartFrame = startFrame
            scheduledEndFrame = endFrame
            player.scheduleSegment(file, startingFrame: start, frameCount: count, at: nil, completionCallbackType: .dataPlayedBack) { [weak self] _ in
                Task { @MainActor in
                    guard let self, self.playbackGeneration == generation else { return }
                    self.currentTime = timeline.seconds(at: endFrame)
                    self.playbackGeneration &+= 1
                    self.player.stop()
                    self.isPlaying = false
                }
            }
            player.play()
            isPlaying = true
            errorMessage = nil
        } catch {
            player.stop()
            engine.stop()
            isPlaying = false
            errorMessage = "Audio output is unavailable: \(error.localizedDescription)"
        }
    }

    private func handleOutputConfigurationChange() {
        guard isPlaying else { return }
        refreshPosition()
        playbackGeneration &+= 1
        player.stop()
        engine.stop()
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
