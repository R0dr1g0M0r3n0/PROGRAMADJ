@main
enum PlaybackTimelineTests {
    static func main() {
        testFrameAndTimeConversionUsesSourceSampleRate()
        testSecondsClampToCompleteSourceBounds()
        testNonFiniteSeekUsesSafeTimelineBoundary()
        testSelectionUsesHalfOpenFrameRanges()
        testFullTrackPlaybackUsesCompleteSourceTimeline()
        testEOFSeekProducesStopInsteadOfAnotherSchedule()
        testAnalysisViewportFollowsFullTrackPlaybackPosition()
        testAnalysisViewportClampsPlaybackAndInvalidInputs()
        testInvalidTimelineAndEmptySelectionAreRejected()
        print("PlaybackTimelineTests passed")
    }

    private static func testFrameAndTimeConversionUsesSourceSampleRate() {
        let timeline = PlaybackTimeline(frameCount: 192_000, sampleRate: 48_000)!
        expect(timeline.frame(at: 1.25) == 60_000, "1.25 seconds must map to source frame 60,000")
        expect(timeline.seconds(at: 60_000) == 1.25, "source frame 60,000 must map back to 1.25 seconds")
    }

    private static func testSecondsClampToCompleteSourceBounds() {
        let timeline = PlaybackTimeline(frameCount: 96_000, sampleRate: 48_000)!
        expect(timeline.frame(at: -2) == 0, "negative seeks must clamp to frame zero")
        expect(timeline.frame(at: 3) == 96_000, "seeks past EOF must clamp to the exclusive end frame")
        expect(timeline.duration == 2, "duration must include all source frames")
    }

    private static func testNonFiniteSeekUsesSafeTimelineBoundary() {
        let timeline = PlaybackTimeline(frameCount: 96_000, sampleRate: 48_000)!
        expect(timeline.frame(at: .nan) == 0, "an undefined seek must return to the safe start boundary")
        expect(timeline.frame(at: .infinity) == timeline.frameCount, "positive infinity must clamp to EOF")
        expect(timeline.frame(at: -.infinity) == 0, "negative infinity must clamp to the beginning")
    }

    private static func testSelectionUsesHalfOpenFrameRanges() {
        let timeline = PlaybackTimeline(frameCount: 480_000, sampleRate: 48_000)!
        let selection = timeline.selection(startSeconds: 1.125, endSeconds: 3.5)
        expect(selection == PlaybackFrameRange(startFrame: 54_000, endFrame: 168_000), "selection bounds must map to exact source frames")
        expect(selection?.frameCount == 114_000, "selection end must be exclusive")
        expect(timeline.selection(startSeconds: 3.5, endSeconds: 1.125) == nil, "reversed selection must be rejected")
    }

    private static func testFullTrackPlaybackUsesCompleteSourceTimeline() {
        let timeline = PlaybackTimeline(frameCount: 8_640_000, sampleRate: 48_000)!
        let range = timeline.fullTrackRange(fromSeconds: 73)
        expect(range == PlaybackFrameRange(startFrame: 3_504_000, endFrame: 8_640_000), "full-track playback must start at the seek position and reach source EOF, not stop at the 60-second analysis window")
    }

    private static func testEOFSeekProducesStopInsteadOfAnotherSchedule() {
        let timeline = PlaybackTimeline(frameCount: 8_640_000, sampleRate: 48_000)!
        expect(timeline.seekAction(at: timeline.duration) == .stopAtEnd(frame: timeline.frameCount), "seeking to EOF must stop scheduled playback")
        expect(timeline.seekAction(at: 73) == .schedule(fromFrame: 3_504_000), "seeking before EOF must schedule from the requested source frame")
    }

    private static func testAnalysisViewportFollowsFullTrackPlaybackPosition() {
        let timeline = PlaybackTimeline(frameCount: 8_640_000, sampleRate: 48_000)!
        let viewport = PlaybackTimeline.analysisViewport(playhead: 73, analysisDuration: 60, zoom: 1, sourceDuration: timeline.duration)
        expect(viewport.start == 43, "viewport should follow the full-track playhead beyond the first analysis window")
        expect(viewport.duration == 60, "analysis viewport should retain its bounded window duration")
        expect(viewport.start <= 73 && 73 <= viewport.start + viewport.duration, "full-track playhead should remain in the displayed time range")
    }

    private static func testAnalysisViewportClampsPlaybackAndInvalidInputs() {
        let atEnd = PlaybackTimeline.analysisViewport(playhead: .infinity, analysisDuration: 60, zoom: .nan, sourceDuration: 90)
        expect(atEnd.start == 0 && atEnd.duration == 60, "non-finite position and zoom should yield a safe full analysis window")
        let shortTrack = PlaybackTimeline.analysisViewport(playhead: -5, analysisDuration: 60, zoom: 32, sourceDuration: 0.005)
        expect(shortTrack.start == 0 && shortTrack.duration == 0.005, "viewport must stay within very short source bounds")
    }

    private static func testInvalidTimelineAndEmptySelectionAreRejected() {
        expect(PlaybackTimeline(frameCount: 0, sampleRate: 48_000) == nil, "empty sources must be rejected")
        expect(PlaybackTimeline(frameCount: 10, sampleRate: 0) == nil, "invalid sample rates must be rejected")
        let timeline = PlaybackTimeline(frameCount: 100, sampleRate: 100)
        expect(timeline?.selection(startSeconds: 0.5, endSeconds: 0.5) == nil, "empty selections must be rejected")
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else { fatalError(message) }
    }
}
