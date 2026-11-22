import Foundation

@main
enum PlaybackTimelineTests {
    static func main() {
        testFrameAndTimeConversionUsesSourceSampleRate()
        testSampleViewportMapsPixelsToBoundedFrames()
        testSampleViewportMapsFramesToPixelCenters()
        testSampleViewportRejectsInvalidGeometryAndInvisibleFrames()
        testSampleDrawStrokeMapsPixelsToBoundedNormalizedAmplitudes()
        testSampleAmplitudeTransformMatchesRenderedWaveform()
        testDrawPatchesSurviveUncachedViewportReloads()
        testDrawPatchCapacityRejectsNewEditsAtomically()
        testRequestedViewportMovesInsideCachedSampleWindow()
        testChangingSampleSourceInvalidatesCachedWindow()
        testStaleAnalysisCompletionIsRejectedAfterNewerRequest()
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

    private static func testSampleViewportMapsPixelsToBoundedFrames() {
        let viewport = SampleViewport(frameCount: 100, startFrame: 20, endFrame: 30)!
        expect(viewport.frame(atPixelX: 0, width: 100) == 20, "left edge must map to first visible frame")
        expect(viewport.frame(atPixelX: 50, width: 100) == 25, "pixel center must map deterministically into the visible range")
        expect(viewport.frame(atPixelX: 100, width: 100) == 29, "right edge must map to the final visible frame, not the exclusive end")
        expect(viewport.frame(atPixelX: -10, width: 100) == 20, "coordinates before the viewport must clamp to its first frame")
        expect(viewport.frame(atPixelX: 110, width: 100) == 29, "coordinates after the viewport must clamp to its last frame")
    }

    private static func testSampleViewportMapsFramesToPixelCenters() {
        let viewport = SampleViewport(frameCount: 100, startFrame: 20, endFrame: 30)!
        expect(viewport.pixelX(forFrame: 20, width: 100) == 5, "first frame should map to the center of its pixel cell")
        expect(viewport.pixelX(forFrame: 29, width: 100) == 95, "last frame should map to the center of its pixel cell")
        expect(viewport.pixelX(forFrame: 30, width: 100) == nil, "exclusive end frame is outside the visible viewport")
    }

    private static func testSampleViewportRejectsInvalidGeometryAndInvisibleFrames() {
        expect(SampleViewport(frameCount: 100, startFrame: 20, endFrame: 20) == nil, "empty visible ranges must be rejected")
        expect(SampleViewport(frameCount: 100, startFrame: 20, endFrame: 101) == nil, "visible ranges beyond source EOF must be rejected")
        let viewport = SampleViewport(frameCount: 100, startFrame: 20, endFrame: 30)!
        expect(viewport.frame(atPixelX: .nan, width: 100) == nil, "non-finite pixel coordinates must be rejected")
        expect(viewport.frame(atPixelX: 10, width: 0) == nil, "zero-width viewports must be rejected")
        expect(viewport.pixelX(forFrame: 19, width: 100) == nil, "frames before the viewport must not produce hit positions")
    }

    private static func testSampleDrawStrokeMapsPixelsToBoundedNormalizedAmplitudes() {
        let viewport = SampleViewport(frameCount: 100, startFrame: 20, endFrame: 30)!
        var stroke = SampleDrawStroke(viewport: viewport)
        expect(stroke.append(pixelX: 0, y: 0, width: 100, height: 20), "first pointer sample should start a stroke")
        expect(stroke.append(pixelX: 40, y: 20, width: 100, height: 20), "next pointer sample should extend the stroke")
        expect(stroke.segment == SampleDrawSegment(startFrame: 20, samples: [1, 0.5, 0, -0.5, -1]), "stroke should map x to frames and linearly fill skipped frames")
        expect(!stroke.append(pixelX: .nan, y: 10, width: 100, height: 20), "non-finite pointer positions should not alter a stroke")

        var clampedStroke = SampleDrawStroke(viewport: viewport)
        expect(clampedStroke.append(pixelX: -20, y: 40, width: 100, height: 20), "out-of-view pointer coordinates should clamp to visible edges")
        expect(clampedStroke.segment == SampleDrawSegment(startFrame: 20, samples: [-1]), "amplitude must clamp to normalized [-1, 1]")
        var invalidGeometryStroke = SampleDrawStroke(viewport: viewport)
        expect(!invalidGeometryStroke.append(pixelX: 10, y: 10, width: 0, height: 20), "invalid geometry should be rejected")
    }

    private static func testSampleAmplitudeTransformMatchesRenderedWaveform() {
        let height = 68.0
        let amplitudes: [Float] = [1, 0.5, 0, -0.5, -1]
        for amplitude in amplitudes {
            guard let y = SampleAmplitudeTransform.yPosition(for: amplitude, height: height),
                  let mappedAmplitude = SampleAmplitudeTransform.amplitude(at: y, height: height) else {
                fatalError("valid waveform amplitude and canvas geometry should map")
            }
            expect(abs(mappedAmplitude - amplitude) < 0.00001, "pointer-to-amplitude mapping must invert the rendered sample y-position")
        }
        guard let fullScaleY = SampleAmplitudeTransform.yPosition(for: 1, height: height) else {
            fatalError("valid full-scale amplitude should have a display position")
        }
        expect(abs(fullScaleY - 4.08) < 0.000000001, "positive full scale should render at 6% of canvas height")
        expect(SampleAmplitudeTransform.amplitude(at: 34, height: height) == 0, "canvas center should map to silence")
        expect(SampleAmplitudeTransform.amplitude(at: 0, height: height) == 1, "pointer above the positive waveform limit should clamp to full scale")
        expect(SampleAmplitudeTransform.amplitude(at: .nan, height: height) == nil, "non-finite pointer y should be rejected")
    }

    private static func testDrawPatchesSurviveUncachedViewportReloads() {
        let source = URL(fileURLWithPath: "/audio/track-a.wav")
        var patches = SampleDrawPatchStore(maximumPatchCount: 8)
        patches.reset(for: source)
        expect(patches.record(sourceURL: source, startFrame: 100, channelIndex: 1, channelCount: 2, samples: [-0.75, 0.5]), "valid Draw patch should be retained")

        let firstSourceWindow: [Float] = [0, 10, 1, 11, 2, 12, 3, 13, 4, 14, 5, 15]
        guard let firstWorkingWindow = patches.applying(to: firstSourceWindow, sourceURL: source, startFrame: 98, channelCount: 2) else {
            fatalError("patches should apply to an overlapping bounded viewport")
        }
        expect(firstWorkingWindow == [0, 10, 1, 11, 2, -0.75, 3, 0.5, 4, 14, 5, 15], "patch application should change only edited channel samples in the window")

        let reloadedSourceWindow: [Float] = [1, 11, 2, 12, 3, 13, 4, 14]
        guard let reloadedWorkingWindow = patches.applying(to: reloadedSourceWindow, sourceURL: source, startFrame: 99, channelCount: 2) else {
            fatalError("retained edits should reapply after a cache-miss viewport reload")
        }
        expect(reloadedWorkingWindow == [1, 11, 2, -0.75, 3, 0.5, 4, 14], "uncached reload should preserve edits while leaving unedited source samples unchanged")
        expect(reloadedSourceWindow == [1, 11, 2, 12, 3, 13, 4, 14], "overlay application must leave freshly decoded source PCM immutable")
    }

    private static func testDrawPatchCapacityRejectsNewEditsAtomically() {
        let source = URL(fileURLWithPath: "/audio/track-b.wav")
        var patches = SampleDrawPatchStore(maximumPatchCount: 2)
        patches.reset(for: source)
        expect(patches.record(sourceURL: source, startFrame: 10, channelIndex: 0, channelCount: 1, samples: [0.25, 0.5]), "patches up to configured bound should be accepted")
        expect(!patches.record(sourceURL: source, startFrame: 12, channelIndex: 0, channelCount: 1, samples: [-0.5]), "patches beyond the configured bound should be rejected")
        expect(patches.patchCount == 2, "capacity rejection must not partially retain the rejected stroke")
    }

    private static func testRequestedViewportMovesInsideCachedSampleWindow() {
        let source = URL(fileURLWithPath: "/audio/track-a.wav")
        var state = SampleWindowViewportState()
        state.installCache(sourceURL: source, range: PlaybackFrameRange(startFrame: 100, endFrame: 200))

        let requested = PlaybackFrameRange(startFrame: 125, endFrame: 150)
        let canReuse = state.request(sourceURL: source, range: requested)

        expect(canReuse, "a requested subrange of the same source cache should not trigger another PCM read")
        expect(state.requestedRange == requested, "the visible range must update to the new request, not remain at cached bounds")
        expect(state.canRenderCachedWindow, "the cached window should render when it covers the requested range")
    }

    private static func testChangingSampleSourceInvalidatesCachedWindow() {
        let originalSource = URL(fileURLWithPath: "/audio/track-a.wav")
        let nextSource = URL(fileURLWithPath: "/audio/track-b.wav")
        var state = SampleWindowViewportState()
        state.installCache(sourceURL: originalSource, range: PlaybackFrameRange(startFrame: 100, endFrame: 200))

        let canReuse = state.request(sourceURL: nextSource, range: PlaybackFrameRange(startFrame: 100, endFrame: 150))

        expect(!canReuse, "a cache from another source URL must never satisfy the requested PCM window")
        expect(!state.canRenderCachedWindow, "samples from the previous source must not remain renderable after a source switch")
    }

    private static func testStaleAnalysisCompletionIsRejectedAfterNewerRequest() {
        var requests = AnalysisRequestGeneration()
        let trackARequest = requests.begin()
        let trackBRequest = requests.begin()

        expect(!requests.accepts(trackARequest), "analysis completing for the previously selected track must be rejected")
        expect(requests.accepts(trackBRequest), "analysis completing for the active track must be accepted")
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
