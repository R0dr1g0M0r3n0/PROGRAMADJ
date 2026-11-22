import Foundation

struct PlaybackFrameRange: Equatable {
    let startFrame: UInt64
    let endFrame: UInt64

    var frameCount: UInt64 { endFrame - startFrame }
}

enum PlaybackSeekAction: Equatable {
    case schedule(fromFrame: UInt64)
    case stopAtEnd(frame: UInt64)
}

struct PlaybackTimeRange: Equatable {
    let start: Double
    let duration: Double
}

struct AnalysisRequestGeneration {
    private(set) var currentRequestID: UUID?

    mutating func begin() -> UUID {
        let requestID = UUID()
        currentRequestID = requestID
        return requestID
    }

    func accepts(_ requestID: UUID) -> Bool {
        currentRequestID == requestID
    }
}

struct SampleViewport: Equatable {
    let frameCount: UInt64
    let startFrame: UInt64
    let endFrame: UInt64

    init?(frameCount: UInt64, startFrame: UInt64, endFrame: UInt64) {
        guard frameCount > 0, startFrame < endFrame, endFrame <= frameCount else { return nil }
        self.frameCount = frameCount
        self.startFrame = startFrame
        self.endFrame = endFrame
    }

    var visibleFrameCount: UInt64 { endFrame - startFrame }

    func frame(atPixelX x: Double, width: Double) -> UInt64? {
        guard x.isFinite, width.isFinite, width > 0 else { return nil }
        let boundedX = min(max(x, 0), width)
        let pixelFraction = boundedX / width
        let lastVisibleOffset = visibleFrameCount - 1
        let scaledOffset = pixelFraction * Double(visibleFrameCount)
        let offset = pixelFraction >= 1 || scaledOffset >= Double(lastVisibleOffset)
            ? lastVisibleOffset
            : UInt64(scaledOffset.rounded(.down))
        return startFrame + offset
    }

    func pixelX(forFrame frame: UInt64, width: Double) -> Double? {
        guard width.isFinite, width > 0, frame >= startFrame, frame < endFrame else { return nil }
        let offset = frame - startFrame
        return (Double(offset) + 0.5) / Double(visibleFrameCount) * width
    }
}

struct SampleWindowViewportState: Equatable {
    private(set) var requestedSourceURL: URL? = nil
    private(set) var requestedRange: PlaybackFrameRange? = nil
    private(set) var cachedSourceURL: URL? = nil
    private(set) var cachedRange: PlaybackFrameRange? = nil

    var canRenderCachedWindow: Bool {
        guard requestedSourceURL == cachedSourceURL,
              let requestedRange,
              let cachedRange else { return false }
        return requestedRange.startFrame >= cachedRange.startFrame
            && requestedRange.endFrame <= cachedRange.endFrame
    }

    @discardableResult
    mutating func request(sourceURL: URL, range: PlaybackFrameRange) -> Bool {
        requestedSourceURL = sourceURL
        requestedRange = range
        guard cachedSourceURL == sourceURL else {
            cachedSourceURL = nil
            cachedRange = nil
            return false
        }
        return canRenderCachedWindow
    }

    mutating func installCache(sourceURL: URL, range: PlaybackFrameRange) {
        cachedSourceURL = sourceURL
        cachedRange = range
    }

    mutating func clear() {
        requestedSourceURL = nil
        requestedRange = nil
        cachedSourceURL = nil
        cachedRange = nil
    }
}

struct PlaybackTimeline: Equatable {
    let frameCount: UInt64
    let sampleRate: Double

    init?(frameCount: UInt64, sampleRate: Double) {
        guard frameCount > 0, sampleRate.isFinite, sampleRate > 0 else { return nil }
        self.frameCount = frameCount
        self.sampleRate = sampleRate
    }

    var duration: Double { Double(frameCount) / sampleRate }

    func frame(at seconds: Double) -> UInt64 {
        if seconds.isNaN { return 0 }
        guard seconds.isFinite else { return seconds.sign == .minus ? 0 : frameCount }
        let bounded = min(max(seconds, 0), duration)
        return min(UInt64((bounded * sampleRate).rounded(.down)), frameCount)
    }

    func seconds(at frame: UInt64) -> Double {
        Double(min(frame, frameCount)) / sampleRate
    }

    func fullTrackRange(fromSeconds seconds: Double) -> PlaybackFrameRange? {
        let start = frame(at: seconds)
        guard start < frameCount else { return nil }
        return PlaybackFrameRange(startFrame: start, endFrame: frameCount)
    }

    func seekAction(at seconds: Double) -> PlaybackSeekAction {
        let frame = frame(at: seconds)
        return frame == frameCount ? .stopAtEnd(frame: frame) : .schedule(fromFrame: frame)
    }

    static func analysisViewport(playhead: Double, analysisDuration: Double, zoom: Double, sourceDuration: Double) -> PlaybackTimeRange {
        let duration = sourceDuration.isFinite && sourceDuration > 0 ? sourceDuration : max(analysisDuration, 0.01)
        let boundedAnalysisDuration = min(max(analysisDuration, 0.01), duration)
        let boundedZoom = zoom.isFinite ? max(zoom, 1) : 1
        let visibleDuration = min(duration, max(boundedAnalysisDuration / boundedZoom, min(0.01, duration)))
        let boundedPlayhead = playhead.isFinite ? min(max(playhead, 0), duration) : 0
        let start = min(max(0, boundedPlayhead - visibleDuration / 2), max(0, duration - visibleDuration))
        return PlaybackTimeRange(start: start, duration: visibleDuration)
    }

    func selection(startSeconds: Double, endSeconds: Double) -> PlaybackFrameRange? {
        let start = frame(at: startSeconds)
        let end = frame(at: endSeconds)
        guard end > start else { return nil }
        return PlaybackFrameRange(startFrame: start, endFrame: end)
    }
}
