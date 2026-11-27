import Foundation
import UniformTypeIdentifiers

@main
enum SourceCheckTests {
    @MainActor
    static func main() async {
        if CommandLine.arguments.contains("--flac-decode-only") {
            testFLACDecoderHelperUsesLibFLAC()
            print("FLAC decode helper passed")
            return
        }
        testCompactSourceFacts()
        testCompactLayout()
        testSpekDemoScale()
        testSyntheticLibrarySelection()
        testVisualPresentation()
        testStreamingSpectrum()
        testBandPower()
        testSelectedFLACPresentation()
        testSpectrumRequestIsolation()
        testFLACDecoderHelperUsesLibFLAC()
        await testFLACStreamInfo()
        testFLACStreamInfo48kStereo24Bit()
        testFLACAuthorization()
        testSharedIndividualSelection()
        testIndividualFileAuthorization()
        testSelectedFileMetadata()
        testAuthorizedMediaScanFacts()
        testAuthorizedCommonAudioMetadata()
        testWorkbenchCanOpenAndReturnFromSourceCheck()
        testModesExposeSpekAndFakinTheFunk()
        testFakinRowHover()
        testSourceCheckModeSelectionSwitchesBothWays()
        testMetadataContractHasThirtyFourColumns()
        testColumnWidthsAreBoundedAndIndependent()
        testFolderSidebarUsesSpanishSyntheticDemoFolders()
        testFolderSidebarStartsWithAllMusicSelectedAndCanSelectFolder()
        testFolderSelectionScopesTracksToSelectedFolder()
        testAgentControlFolderAuthorizationUsesVersionedExistingCommand()
        testAgentControlFolderAuthorizationDecodesOnlyAuthorizedMediaSummaries()
        testAgentControlFolderAuthorizationPreservesRemoteAndProtocolErrors()
        testAgentControlClientUsesTheExistingAuthorizationPathAndTimeout()
        testFolderAuthorizationUsesAnInProcessProtocolWithoutPlaybackDependencies()
        testMediaOnlyAuthorizerUsesInProcessAuthorizationAndPersistsAPICompatibleRecords()
        testMediaOnlyAuthorizerPreservesTypedUnavailableAndAuthorizationFailures()
        testAuthorizedSelectionIsExplicitAndBoundToCurrentSummaries()
        testSharedStateStoreProducesBoundedSerializableSnapshot()
        testLifecycleOwnedStateIsSharedBySourceCheckAndStatusDispatcher()
        testStatusAdapterPreservesExistingAgentControlV1Response()
        testStatusAdapterIncludesBoundedSourceCheckSnapshotWithoutPaths()
        testStatusAdapterRejectsIncompatibleAgentControlResponse()
        testStatusDispatcherProducesExistingV1StatusEnvelope()
        testStatusDispatcherRejectsInvalidRequestsWithoutCallingProviders()
        testStatusDispatcherBoundsResponsesAndRejectsPathOrBookmarkData()
        print("SourceCheckTests passed")
    }

    private static func testCompactSourceFacts() {
        var state = SourceCheckStateStore()
        expect(state.compactSourceFacts.contains("Demo") && state.compactSourceFacts.contains("PCM") && state.compactSourceFacts.contains("16 bit"), "demo facts follow the selected synthetic track")
        state.recordAuthorizedMedia([SourceCheckAuthorizedMediaSummary(id: "real", name: "Real.flac")])
        state.selectAuthorizedMedia(id: "real")
        expect(!state.compactSourceFacts.contains("PCM") && state.compactSourceFacts.contains("desconocido"), "unread real facts remain unknown")
        state.recordFLACStreamInfo(.success(SourceCheckFLACStreamInfo(sampleRate: 8000, channels: 1, bitsPerSample: 16, totalSamples: 0)), for: "real")
        expect(state.compactSourceFacts.contains("FLAC") && state.compactSourceFacts.contains("8000 Hz") && state.compactSourceFacts.contains("duración desconocida"), "FLAC facts reflect the header without inventing duration")
    }

    private static func testCompactLayout() {
        expect(SourceCheckLayout.librarySidebarWidth == 216, "library belongs in the left sidebar")
        expect(SourceCheckLayout.spectrumMinimumHeight <= 100, "spectrum can fit a typical viewport")
    }

    private static func testSpekDemoScale() {
        expect(SourceCheckSpekDemo.frequencyLabels == ["24 kHz", "20 kHz", "10 kHz", "1 kHz", "0 Hz"], "frequency scale must match the mockup")
        expect(SourceCheckSpekDemo.intensityLabels.first == "0 dB" && SourceCheckSpekDemo.intensityLabels.last == "−120 dB", "intensity scale must run from 0 to −120 dB")
        expect(SourceCheckSpekDemo.timeLabels.first == "00:00" && SourceCheckSpekDemo.timeLabels.last == "03:30", "time scale must describe the synthetic example")
        let energy = SourceCheckSpekDemo.energy(column: 20, row: 27)
        expect(energy >= 0 && energy <= 1 && energy == SourceCheckSpekDemo.energy(column: 20, row: 27), "demo energy must be bounded and deterministic")
    }

    private static func testSyntheticLibrarySelection() {
        var state = SourceCheckStateStore()
        expect(state.visibleSyntheticTracks().count > 1, "initial table contains multiple demo tracks")
        state.setSearchQuery("north arcade")
        expect(state.visibleSyntheticTracks().map(\.id) == ["Blue Current.flac"], "search matches demo artist case-insensitively")
        state.selectSyntheticTrack(id: "Blue Current.flac")
        expect(state.selectedSyntheticTrack?.id == "Blue Current.flac", "preview follows demo selection")
        state.selectSyntheticTrack(id: "missing")
        expect(state.selectedSyntheticTrack?.id == "Blue Current.flac", "unknown demo selection is ignored")
        state.recordAuthorizedMedia([SourceCheckAuthorizedMediaSummary(id: "real", name: "Real.flac")])
        state.selectAuthorizedMedia(id: "real")
        expect(state.selectedSyntheticTrack == nil, "authorized selection clears demo selection")
        state.selectSyntheticTrack(id: "Blue Current.flac")
        expect(state.selectedAuthorizedMedia == nil, "demo selection clears authorized selection")
    }

    private static func testVisualPresentation() {
        let demo = SourceCheckVisualPresentation(selectedMediaName: nil)
        expect(demo.showsSyntheticSpectrum, "empty selection shows a labeled demo")
        expect(demo.sourceTitle == "Archivo de prueba sintético", "demo source must be clearly identified")
        expect(demo.provenanceLabel == "INDETERMINADA", "provenance must not be invented")
        let selected = SourceCheckVisualPresentation(selectedMediaName: "Fixture.flac")
        expect(!selected.showsSyntheticSpectrum, "synthetic spectrum must not represent selected audio")
        expect(selected.sourceTitle == "Fixture.flac", "selected source title uses authorized name")
        expect(selected.provenanceLabel == "INDETERMINADA", "selected provenance remains unknown")
    }

    private static func testBandPower() {
        let fftSize = 256
        func spectrum(_ samples: [Float]) -> [[Float]] {
            let fft = try! SourceCheckStreamingSpectrum(fftSize: fftSize, hopSize: fftSize, maxColumns: 1, channels: 1)
            try! fft.append(samples)
            return fft.columns
        }
        let tone = (0..<fftSize).map { Float(sin(2 * Double.pi * 32 * Double($0) / Double(fftSize))) }
        let columns = spectrum(tone)
        func power(_ data: [[Float]], _ rate: Double, _ low: Double, _ high: Double) -> Double? {
            SourceCheckBandPower.measure(columns: data, sampleRate: rate, lowerHz: low, upperHz: high)
        }
        let inBand = power(columns, 8000, 900, 1100)!
        expect(abs(inBand - 0.5) < 0.001, "unit sine band power should be half its squared amplitude")
        expect(power(columns, 8000, 1900, 2100)! < 0.000001, "out-of-band power should be near zero")
        expect(abs(power(columns, 16000, 1800, 2200)! - inBand) < 0.000001, "sample rate sets the frequency mapping")
        expect(power(spectrum(Array(repeating: 0, count: fftSize)), 8000, 0, 4000) == 0, "silence has zero power")
        let dc = spectrum(Array(repeating: 1, count: fftSize))
        let nyquist = spectrum((0..<fftSize).map { $0.isMultiple(of: 2) ? 1 : -1 })
        expect(abs(power(dc, 8000, 0, 4000)! - 1) < 0.00001, "DC must not be doubled")
        expect(abs(power(nyquist, 8000, 0, 4000)! - 1) < 0.00001, "Nyquist must not be doubled")
        expect(power(columns, 8000, 0, 4001) == nil, "above-Nyquist bands are unavailable")
        expect(power(columns, 0, 0, 1000) == nil && power(columns, .nan, 0, 1000) == nil, "invalid sample rates are unavailable")
        expect(power(columns, 8000, 1000, 1000) == nil && power(columns, 8000, -1, 1000) == nil, "invalid bands are unavailable")
        expect(power([], 8000, 0, 1000) == nil, "empty spectrum is unavailable")
        var invalidMagnitude = columns[0]
        invalidMagnitude[100] = .nan
        expect(power([invalidMagnitude], 8000, 0, 1000) == nil, "NaN magnitude outside the selected band is unavailable")
        invalidMagnitude[100] = -1
        expect(power([invalidMagnitude], 8000, 0, 1000) == nil, "negative magnitude outside the selected band is unavailable")
        expect(power([columns[0], Array(columns[0].dropLast())], 8000, 0, 1000) == nil, "mismatched columns are unavailable")
        expect(power(columns, 8000, 1, 2) == nil, "band with no bin centers is unavailable")
    }

    private static func testStreamingSpectrum() {
        let fft = try! SourceCheckStreamingSpectrum(fftSize: 256, hopSize: 128, maxColumns: 8, channels: 1)
        let tone = (0..<800).map { Float(sin(2.0 * Double.pi * 1000.0 * Double($0) / 8000.0)) }
        try! fft.append(Array(tone.prefix(301)))
        try! fft.append(Array(tone.dropFirst(301)))
        let columns = fft.columns
        expect(columns.count == 5, "streamed windows must overlap across chunks")
        let peak = columns[0].indices.max(by: { columns[0][$0] < columns[0][$1] })!
        expect(peak == 32, "1 kHz tone at 8 kHz must peak at FFT bin 32")
        expect((try? SourceCheckStreamingSpectrum(fftSize: 256, hopSize: 128, maxColumns: 0, channels: 1)) == nil, "invalid limit rejected")
        let bounded = try! SourceCheckStreamingSpectrum(fftSize: 256, hopSize: 128, maxColumns: 1, channels: 1)
        expect((try? bounded.append(tone)) == nil, "column limit must fail rather than truncate silently")
        let cancelled = try! SourceCheckStreamingSpectrum(fftSize: 256, hopSize: 128, maxColumns: 8, channels: 1)
        expect((try? cancelled.append(tone, isCancelled: { true })) == nil, "cancellation must stop processing")
    }

    private static func testAuthorizedSelectionIsExplicitAndBoundToCurrentSummaries() {
        var state = SourceCheckStateStore()
        let first = SourceCheckAuthorizedMediaSummary(id: "fixture-1", name: "Fixture One.wav")
        let second = SourceCheckAuthorizedMediaSummary(id: "fixture-2", name: "Fixture Two.wav")
        state.recordAuthorizedMedia([first, second])
        expect(state.selectedAuthorizedMedia == nil, "no media is selected initially")
        state.selectAuthorizedMedia(id: "unknown")
        expect(state.selectedAuthorizedMedia == nil, "unknown identifiers cannot be selected")
        state.selectAuthorizedMedia(id: first.id)
        expect(state.selectedAuthorizedMedia == first, "selection must resolve to an authorized summary")
        expect(state.selectedMediaStatus == "Archivo seleccionado, sin analizar", "selection must explicitly remain unanalysed")
        state.setSearchQuery("not visible")
        expect(state.selectedAuthorizedMedia == first, "filtering must not alter selection")
        state.selectAuthorizedMedia(id: second.id)
        expect(state.selectedAuthorizedMedia == second, "another authorized row replaces selection")
        state.recordAuthorizedMedia([first])
        expect(state.selectedAuthorizedMedia == nil && state.selectedMediaStatus == nil, "removed authorization must clear selection")
    }

    private static func testSelectedFLACPresentation() {
        var state = SourceCheckStateStore()
        let a = SourceCheckAuthorizedMediaSummary(id: "a", name: "A")
        let b = SourceCheckAuthorizedMediaSummary(id: "b", name: "B")
        let info = SourceCheckFLACStreamInfo(sampleRate: 8000, channels: 1, bitsPerSample: 16, totalSamples: 800)
        state.recordAuthorizedMedia([a, b])
        state.selectAuthorizedMedia(id: a.id)
        state.recordFLACStreamInfo(.success(info), for: a.id)
        expect(state.selectedFLACStreamInfo == info, "selected FLAC header must be displayed")
        state.selectAuthorizedMedia(id: b.id)
        expect(state.selectedFLACStreamInfo == nil, "changing selection clears previous info")
        state.recordFLACStreamInfo(.success(info), for: a.id)
        expect(state.selectedFLACStreamInfo == nil, "late results must not attach to another selection")
        state.recordFLACStreamInfo(.failure(.invalidFile), for: b.id)
        expect(state.selectedFLACStreamError == .invalidFile, "header errors must be retained")
        let columns: [[Float]] = [[0.0, 0.8, 0.1], [0.0, 0.2, 0.9]]
        state.recordSpectrum(.success(columns), for: b.id)
        expect(state.selectedSpectrumColumns == columns, "selected result must expose measured spectral columns")
        state.selectAuthorizedMedia(id: a.id)
        expect(state.selectedSpectrumColumns == nil, "changing selection must clear the prior spectrogram")
        state.recordSpectrum(.success(columns), for: b.id)
        expect(state.selectedSpectrumColumns == nil, "late analysis must not attach to another file")
        state.recordSpectrum(.failure(.invalidFile), for: a.id)
        expect(state.selectedSpectrumError == .invalidFile, "analysis errors must be retained without a spectrum")
        state.recordAuthorizedMedia([])
        expect(state.selectedFLACStreamError == nil && state.selectedSpectrumError == nil, "removed selection clears analysis errors")
    }

    private static func testSpectrumRequestIsolation() {
        var state = SourceCheckStateStore()
        let media = SourceCheckAuthorizedMediaSummary(id: "same", name: "same")
        state.recordAuthorizedMedia([media])
        state.selectAuthorizedMedia(id: media.id)
        let old = state.beginSpectrumRequest(for: media.id)!
        state.selectAuthorizedMedia(id: media.id)
        let current = state.beginSpectrumRequest(for: media.id)!
        state.finishSpectrumRequest(.success([[1]]), for: media.id, request: old)
        expect(state.isAnalyzingSelectedMedia && state.selectedSpectrumColumns == nil, "old success cannot complete same-file reselection")
        state.cancelSpectrumRequest(for: media.id, request: old)
        expect(state.isAnalyzingSelectedMedia, "old cancellation cannot cancel current request")
        state.finishSpectrumRequest(.failure(.unavailable), for: media.id, request: old)
        expect(state.selectedSpectrumError == nil, "old error cannot replace current request")
        state.finishSpectrumRequest(.success([[2]]), for: media.id, request: current)
        expect(state.selectedSpectrumColumns == [[2]] && !state.isAnalyzingSelectedMedia, "current request completes")
        state.finishSpectrumRequest(.failure(.unavailable), for: media.id, request: current)
        expect(state.selectedSpectrumError == nil && state.selectedSpectrumColumns == [[2]], "completed request cannot complete twice")
    }

    @MainActor
    private static func testFLACStreamInfo() async {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("TestFixtures/SourceCheck/synthetic-tone.flac")
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("tone.flac")
        try! FileManager.default.copyItem(at: fixture, to: file)
        let suite = "SourceCheckStream.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = file
        let service = SourceCheckMediaFolderAuthorizationService(filePicker: FixedSourceCheckFilePicker(url: file), bookmarkAccess: access, defaults: defaults)
        let item = try! service.authorizeFile()
        let owner = SourceCheckStateOwner()
        owner.recordAuthorizedMedia([item])
        let library = SourceCheckFakinView(stateOwner: owner)
        library.selectAuthorizedMedia(item, using: service)
        expect(owner.stateStore.isAnalyzingSelectedMedia, "library selection must start spectrum analysis")
        for _ in 0..<200 where owner.stateStore.isAnalyzingSelectedMedia {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        expect(owner.stateStore.selectedSpectrumColumns != nil, "library selection must publish measured FLAC spectra")
        let authorizedOwner = SourceCheckStateOwner()
        authorizedOwner.authorizeIndividualFile(using: service)
        expect(authorizedOwner.stateStore.isAnalyzingSelectedMedia, "individual authorization must start FLAC analysis")
        for _ in 0..<200 where authorizedOwner.stateStore.isAnalyzingSelectedMedia {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        expect(authorizedOwner.stateStore.selectedSpectrumColumns != nil, "individual authorization must publish a measured spectrum")

        var decoderCancelled = false
        owner.selectAuthorizedMedia(item, using: service, analyze: { _ in
            do { try await Task.sleep(nanoseconds: 10_000_000_000) }
            catch { decoderCancelled = true; throw error }
            return []
        })
        await Task.yield()
        var removed = owner.stateStore
        removed.recordAuthorizedMedia([])
        owner.replaceStateStore(removed)
        for _ in 0..<100 where !decoderCancelled { await Task.yield() }
        expect(decoderCancelled, "removing a selected authorization must cancel the decoder")
        owner.recordAuthorizedMedia([item])
        decoderCancelled = false
        owner.selectAuthorizedMedia(item, using: service, analyze: { _ in
            do { try await Task.sleep(nanoseconds: 10_000_000_000) }
            catch { decoderCancelled = true; throw error }
            return []
        })
        await Task.yield()
        var synthetic = owner.stateStore
        synthetic.selectSyntheticTrack(id: "Blue Current.flac")
        owner.replaceStateStore(synthetic)
        for _ in 0..<100 where !decoderCancelled { await Task.yield() }
        expect(decoderCancelled, "selecting a synthetic track must cancel the decoder")
        // Replacing the selected source must cancel and clear the analysis status.
        owner.selectAuthorizedMedia(item, using: service)
        var replacement = owner.stateStore
        replacement.selectSyntheticTrack(id: "Blue Current.flac")
        owner.replaceStateStore(replacement)
        expect(owner.authorizationMessage == nil, "changing selection clears the old analysis message")

        // Preserve a valid STREAMINFO header but remove the audio payload.
        let original = try! Data(contentsOf: file)
        try! original.prefix(42).write(to: file)
        owner.selectAuthorizedMedia(item, using: service)
        for _ in 0..<200 where owner.stateStore.isAnalyzingSelectedMedia {
            try? await Task.sleep(nanoseconds: 10_000_000)
        }
        expect(owner.stateStore.selectedSpectrumError != nil, "truncated FLAC analysis must fail")
        expect(owner.authorizationMessage != "Archivo autorizado; iniciando análisis FLAC.", "failure must replace the starting message")
        try! original.write(to: file)
        let input = try! service.boundedFLACInput(for: item.id, maximumBytes: 1_000_000)
        expect(input == (try! Data(contentsOf: fixture)), "bounded input must match the synthetic FLAC")
        expect((try? service.boundedFLACInput(for: item.id, maximumBytes: 16)) == nil, "oversized input must fail")
        expect((try? service.boundedFLACInput(for: item.id, maximumBytes: 1_000_000, isCancelled: { true })) == nil, "cancelled input must fail")
        expect((try? service.boundedFLACInput(for: "unknown", maximumBytes: 1_000_000)) == nil, "unknown input must fail")
        expect((try? service.boundedFLACInput(for: item.id, maximumBytes: 17 * 1024 * 1024)) == nil, "hard input limit cannot be raised")
        var cancellationChecks = 0
        expect((try? service.boundedFLACInput(for: item.id, maximumBytes: 1_000_000, isCancelled: {
            cancellationChecks += 1
            return cancellationChecks > 1
        })) == nil, "cancellation before publication must discard bytes")
        var changed = false
        expect((try? service.boundedFLACInput(for: item.id, maximumBytes: 1_000_000, isCancelled: {
            if !changed {
                changed = true
                try! Data(repeating: 0, count: input.count).write(to: file)
            }
            return false
        })) == nil, "a concurrent file change must discard input")
        try! input.write(to: file)
        var decoded: [Float] = []
        let format = try! service.decodeFLAC(for: item.id, chunkFrames: 128, maximumFrames: 1000) { samples in
            expect(samples.count <= 128, "decoder must bound chunks")
            decoded.append(contentsOf: samples)
        }
        expect(format.sampleRate == 8000 && format.channels == 1 && decoded.count == 800, "synthetic FLAC must decode all frames")
        let flacSpectrum = try! SourceCheckStreamingSpectrum(fftSize: 256, hopSize: 128, maxColumns: 8, channels: 1)
        _ = try! service.decodeFLAC(for: item.id, chunkFrames: 73, maximumFrames: 1000) { try flacSpectrum.append($0) }
        let directSpectrum = try! SourceCheckStreamingSpectrum(fftSize: 256, hopSize: 128, maxColumns: 8, channels: 1)
        try! directSpectrum.append(decoded)
        expect(flacSpectrum.columns == directSpectrum.columns && flacSpectrum.columns.count == 5, "decoded FLAC must produce chunk-independent real spectra")
        expect(flacSpectrum.columns[0].max()! > 0, "decoded tone spectrum must not be silent")
        let analyzedColumns = try! await service.analyzeFLAC(for: item.id)
        expect(analyzedColumns.count == 2, "async FLAC analysis must return bounded windows from decoded samples")
        let analyzedPeak = analyzedColumns[0].indices.max(by: { analyzedColumns[0][$0] < analyzedColumns[0][$1] })!
        expect(analyzedPeak == 28 && analyzedColumns[0][analyzedPeak] > 0.01, "synthetic 440 Hz fixture must be visible at its measured frequency bin")

        expect(decoded.contains { abs($0) > 0.01 }, "decoded tone must not be silent")
        expect((try? service.decodeFLAC(for: item.id, chunkFrames: 128, maximumFrames: 500) { _ in }) == nil, "frame limit must fail")
        expect((try? service.decodeFLAC(for: item.id, chunkFrames: 8193, maximumFrames: 1000) { _ in }) == nil, "chunk limit must fail")
        expect((try? service.decodeFLAC(for: item.id, chunkFrames: 128, maximumFrames: 1000, isCancelled: { true }) { _ in }) == nil, "cancellation must fail")
        expect((try? service.decodeFLAC(for: "unknown", chunkFrames: 128, maximumFrames: 1000) { _ in }) == nil, "unknown authorization must fail")
        var deliveredChunks = 0
        do {
            _ = try service.decodeFLAC(for: item.id, chunkFrames: 128, maximumFrames: 1000, isCancelled: { deliveredChunks > 0 }) { _ in deliveredChunks += 1 }
            expect(false, "mid-stream cancellation must throw")
        } catch is CancellationError {
            expect(deliveredChunks == 1, "cancellation must stop before the next chunk")
        } catch { expect(false, "cancellation must have its own error") }
        let info = try! service.flacStreamInfo(for: item.id)
        expect(info.sampleRate == 8000 && info.channels == 1 && info.bitsPerSample == 16 && info.totalSamples == 800, "STREAMINFO must match the generated FLAC")
        var presentation = SourceCheckStateStore()
        presentation.recordAuthorizedMedia([item])
        presentation.selectAuthorizedMedia(id: item.id)
        presentation.recordFLACStreamInfo(.success(info), for: item.id)
        expect(presentation.selectedFLACStreamInfo == info, "synthetic FLAC data must reach selected presentation")
        presentation.beginSpectrumAnalysis(for: item.id)
        expect(presentation.isAnalyzingSelectedMedia, "analysis enters a visible loading state")
        presentation.recordSpectrum(.success(analyzedColumns), for: item.id)
        expect(presentation.selectedSpectrumColumns == analyzedColumns && !presentation.isAnalyzingSelectedMedia, "measured columns leave loading and become the selected result")
        presentation.beginSpectrumAnalysis(for: item.id)
        presentation.cancelSpectrumAnalysis(for: item.id)
        expect(!presentation.isAnalyzingSelectedMedia && presentation.selectedSpectrumColumns == nil, "cancellation clears partial or stale visualization")
        expect((try? service.flacStreamInfo(for: "unknown")) == nil, "unknown authorization must fail")
        access.resolvedURL = folder
        let grouped = SourceCheckMediaFolderAuthorizationService(folderPicker: FixedSourceCheckFolderPicker(url: folder), bookmarkAccess: access, defaults: defaults)
        let folderItem = try! grouped.authorizeFolder().first!
        expect(try! grouped.boundedFLACInput(for: folderItem.id, maximumBytes: 1_000_000) == input, "folder-scoped input must match")
        expect(try! grouped.flacStreamInfo(for: folderItem.id) == info, "folder scope reads the selected regular file")
        var folderFrames = 0
        _ = try! grouped.decodeFLAC(for: folderItem.id, chunkFrames: 64, maximumFrames: 1000) { folderFrames += $0.count }
        expect(folderFrames == 800, "folder authorization must decode through its descriptor")
        access.resolvedURL = file
        try! Data([0x66, 0x4c, 0x61, 0x43]).write(to: file)
        expect((try? service.flacStreamInfo(for: item.id)) == nil, "truncated FLAC must fail")
        expect((try? service.decodeFLAC(for: item.id, chunkFrames: 128, maximumFrames: 1000) { _ in }) == nil, "truncated FLAC decode must fail")
        try! FileManager.default.removeItem(at: file)
        try! FileManager.default.createSymbolicLink(at: file, withDestinationURL: fixture)
        expect((try? service.boundedFLACInput(for: item.id, maximumBytes: 1_000_000)) == nil, "input must reject symlink replacement")
        expect((try? service.flacStreamInfo(for: item.id)) == nil, "symlink replacement must fail")
        expect((try? service.decodeFLAC(for: item.id, chunkFrames: 128, maximumFrames: 1000) { _ in }) == nil, "decoder must reject symlink replacement")
        access.resolvedURL = folder
        expect((try? grouped.flacStreamInfo(for: folderItem.id)) == nil, "folder reads reject symlink replacement")
        expect(access.acquiredURLs == access.releasedURLs, "FLAC reads must balance scoped access")
    }

    @MainActor
    private static func testFLACDecoderHelperUsesLibFLAC() {
        expect(!SourceCheckFLACDecoder.runtimeVersion.isEmpty,
               "the FLAC decode helper must use the linked libFLAC runtime")
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let fixture = root.appendingPathComponent("TestFixtures/SourceCheck/synthetic-tone.flac")
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("tone.flac")
        try! FileManager.default.copyItem(at: fixture, to: file)
        let suite = "SourceCheckFLACDecodeOnly.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = file
        let service = SourceCheckMediaFolderAuthorizationService(
            filePicker: FixedSourceCheckFilePicker(url: file), bookmarkAccess: access, defaults: defaults
        )
        let item = try! service.authorizeFile()
        var decoded: [Float] = []
        var chunkCount = 0
        let format = try! service.decodeFLAC(for: item.id, chunkFrames: 73, maximumFrames: 1000) { samples in
            expect(samples.count <= 73, "libFLAC decoder must respect the requested frame chunk limit")
            chunkCount += 1
            decoded.append(contentsOf: samples)
        }
        expect(format.sampleRate == 8000 && format.channels == 1 && decoded.count == 800,
               "libFLAC decoder must return the full synthetic FLAC stream and format")
        expect(chunkCount > 1 && decoded.contains { abs($0) > 0.01 },
               "libFLAC decoder must deliver bounded, non-silent sample chunks")
        expect(access.acquiredURLs == access.releasedURLs,
               "libFLAC decoding must balance authorized security-scoped access")
        expect((try? service.decodeFLAC(for: item.id, chunkFrames: 73, maximumFrames: 500) { _ in }) == nil,
               "libFLAC decoder must reject streams above the caller frame limit")

        let fixture24Bit = root.appendingPathComponent("TestFixtures/SourceCheck/streaminfo-48khz-stereo-24bit.flac")
        let file24Bit = folder.appendingPathComponent("stereo-24bit.flac")
        try! FileManager.default.copyItem(at: fixture24Bit, to: file24Bit)
        let suite24Bit = "SourceCheckFLACDecode24Bit.\(UUID().uuidString)"
        let defaults24Bit = UserDefaults(suiteName: suite24Bit)!
        defer { defaults24Bit.removePersistentDomain(forName: suite24Bit) }
        let access24Bit = RecordingSourceCheckBookmarkAccess()
        access24Bit.resolvedURL = file24Bit
        let service24Bit = SourceCheckMediaFolderAuthorizationService(
            filePicker: FixedSourceCheckFilePicker(url: file24Bit), bookmarkAccess: access24Bit, defaults: defaults24Bit
        )
        let item24Bit = try! service24Bit.authorizeFile()
        var stereoSamples: [Float] = []
        let stereoFormat = try! service24Bit.decodeFLAC(for: item24Bit.id, chunkFrames: 4096, maximumFrames: 60_000) {
            stereoSamples.append(contentsOf: $0)
        }
        expect(stereoFormat.sampleRate == 48_000 && stereoFormat.channels == 2 && stereoSamples.count == 120_000,
               "libFLAC must decode the full 48 kHz stereo 24-bit FLAC")
        expect(stereoSamples.allSatisfy(\.isFinite) && stereoSamples.contains { abs($0) > 0.01 },
               "24-bit FLAC output must be finite and contain measured audio")
        expect(access24Bit.acquiredURLs == access24Bit.releasedURLs,
               "24-bit FLAC decoding must balance authorized security-scoped access")

        // 128 lossless 24-bit stereo frames, alternating (0.5, -0.25) and (-0.5, 0.25).
        // Distinct channels make interleaving, sign, scaling and channel order observable.
        let knownStereo = Data(base64Encoded: "ZkxhQwAAACIQABAAAABZAABZAfQDcAAAAICA2InYniOgn/dmTAqqxLjrhAAAKCAAAAByZWZlcmVuY2UgbGliRkxBQyAxLjUuMCAyMDI1MDIxMQAAAAD/+GSMAH85QQAABedABwAmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZoIAABPnQAcAJmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmZmaloQ==")!
        let knownFile = folder.appendingPathComponent("known-stereo.flac")
        try! knownStereo.write(to: knownFile)
        let knownSuite = "SourceCheckKnownStereo.\(UUID().uuidString)"
        let knownDefaults = UserDefaults(suiteName: knownSuite)!
        defer { knownDefaults.removePersistentDomain(forName: knownSuite) }
        let knownAccess = RecordingSourceCheckBookmarkAccess()
        knownAccess.resolvedURL = knownFile
        let knownService = SourceCheckMediaFolderAuthorizationService(
            filePicker: FixedSourceCheckFilePicker(url: knownFile), bookmarkAccess: knownAccess, defaults: knownDefaults
        )
        let knownItem = try! knownService.authorizeFile()
        var knownSamples: [Float] = []
        let knownFormat = try! knownService.decodeFLAC(for: knownItem.id, chunkFrames: 17, maximumFrames: 128) {
            knownSamples.append(contentsOf: $0)
        }
        expect(knownFormat.channels == 2 && knownSamples.count == 256, "known stereo fixture must decode 128 frames")
        for frame in 0..<128 {
            let sign: Float = frame.isMultiple(of: 2) ? 1 : -1
            expect(abs(knownSamples[frame * 2] - sign * 0.5) < 0.000001, "left channel must retain its known 24-bit value")
            expect(abs(knownSamples[frame * 2 + 1] + sign * 0.25) < 0.000001, "right channel must retain its known 24-bit value")
        }
        expect(knownAccess.acquiredURLs == knownAccess.releasedURLs, "known stereo decoding must balance authorized access")
    }

    @MainActor
    private static func testFLACStreamInfo48kStereo24Bit() {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("TestFixtures/SourceCheck/streaminfo-48khz-stereo-24bit.flac")
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("tone.flac")
        try! FileManager.default.copyItem(at: fixture, to: file)
        let suite = "SourceCheckStreamInfo48k.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = file
        let service = SourceCheckMediaFolderAuthorizationService(filePicker: FixedSourceCheckFilePicker(url: file), bookmarkAccess: access, defaults: defaults)
        let item = try! service.authorizeFile()

        let info = try! service.flacStreamInfo(for: item.id)
        expect(info.sampleRate == 48_000, "generated FLAC sample rate must be 48 kHz")
        expect(info.channels == 2, "generated FLAC must be stereo")
        expect(info.bitsPerSample == 24, "generated FLAC must be 24-bit")
        expect(info.totalSamples == 60_000, "generated FLAC must report all 60,000 samples")
        expect(Double(info.totalSamples) / Double(info.sampleRate) == 1.25, "generated FLAC duration must be 1.25 seconds")
    }

    @MainActor
    private static func testFLACAuthorization() {
        let flacType = UTType(filenameExtension: "flac")!
        expect(flacType.identifier == "org.xiph.flac" && flacType.conforms(to: .audio) && !flacType.isDynamic, "FLAC must resolve to a registered audio type")
        expect(SystemSourceCheckMediaFilePicker.allowedContentTypes.contains(flacType), "the native picker must admit FLAC")
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("synthetic.FLAC")
        try! Data([0x66, 0x4c, 0x61, 0x43]).write(to: file)
        let link = folder.appendingPathComponent("link.flac")
        try! FileManager.default.createSymbolicLink(at: link, withDestinationURL: file)
        let suite = "SourceCheckFLAC.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = file
        let single = SourceCheckMediaFolderAuthorizationService(filePicker: FixedSourceCheckFilePicker(url: file), bookmarkAccess: access, defaults: defaults)
        let selected = try! single.authorizeFile()
        expect(selected.name == "synthetic", "individual FLAC selection is accepted case-insensitively")
        let metadata = try! single.metadata(for: selected.id)
        expect(metadata.size == 4 && metadata.modifiedAt.timeIntervalSince1970 > 0, "individual FLAC exposes filesystem metadata")
        expect(access.bookmarkedURLs == [file] && access.readOnlyBookmarkRequests == 1, "individual FLAC grants only read-only file scope")
        let linkService = SourceCheckMediaFolderAuthorizationService(filePicker: FixedSourceCheckFilePicker(url: link), bookmarkAccess: access, defaults: defaults)
        expectMediaAuthorizationFailure(.invalidFile) { try linkService.authorizeFile() }
        access.resolvedURL = folder
        let grouped = SourceCheckMediaFolderAuthorizationService(folderPicker: FixedSourceCheckFolderPicker(url: folder), bookmarkAccess: access, defaults: defaults)
        let items = try! grouped.authorizeFolder()
        expect(items.count == 1 && items[0].name == "synthetic", "folder enumeration includes FLAC but rejects symlinks")
        expect(try! grouped.metadata(for: items[0].id).size == 4, "folder FLAC exposes filesystem metadata")
        expect(access.acquiredURLs == access.releasedURLs, "all scopes remain balanced")
        var state = SourceCheckStateStore()
        state.recordAuthorizedMedia([selected]); state.selectAuthorizedMedia(id: selected.id)
        expect(state.selectedMediaStatus == "Archivo seleccionado, sin analizar", "FLAC selection is not analysis")
    }

    @MainActor
    private static func testSharedIndividualSelection() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("synthetic.flac")
        try! Data([0]).write(to: file)
        let defaults = UserDefaults(suiteName: "SourceCheckShared.\(UUID().uuidString)")!
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = file
        let service = SourceCheckMediaFolderAuthorizationService(filePicker: FixedSourceCheckFilePicker(url: file), bookmarkAccess: access, defaults: defaults)
        var state = SourceCheckStateStore()
        try! SourceCheckIndividualSelection.authorize(using: service, state: &state)
        expect(state.selectedAuthorizedMedia?.name == "synthetic", "individual selection selects authorized media")
        expect(state.selectedMediaStatus != nil, "selected file remains unanalysed")
        expect(defaults.data(forKey: SourceCheckMediaFolderAuthorizationService.storageKey) == nil, "individual selection never authorizes a folder")
    }

    @MainActor
    private static func testIndividualFileAuthorization() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("fixture.wav")
        try! Data([1, 2, 3]).write(to: file)
        let defaults = UserDefaults(suiteName: "SourceCheckFile.\(UUID().uuidString)")!
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = file
        let service = SourceCheckMediaFolderAuthorizationService(filePicker: FixedSourceCheckFilePicker(url: file), bookmarkAccess: access, defaults: defaults)
        let media = try! service.authorizeFile()
        expect(media.name == "fixture", "chosen file is represented by its name")
        expect(access.acquiredURLs == [file] && access.releasedURLs == [file], "only file scope is acquired and balanced")
        expect(access.bookmarkedURLs == [file] && access.readOnlyBookmarkRequests == 1, "a read-only bookmark belongs to the selected file, not its folder")
        expect(try! service.metadata(for: media.id).size == 3, "file bookmark supplies metadata")
        expect(access.acquiredURLs == [file, file] && access.releasedURLs == [file, file], "metadata uses only file scope")
        expect(defaults.data(forKey: SourceCheckMediaFolderAuthorizationService.storageKey) == nil, "file authorization does not change folder records")
        let cancelled = SourceCheckMediaFolderAuthorizationService(filePicker: FixedSourceCheckFilePicker(url: nil), bookmarkAccess: access, defaults: defaults)
        expectMediaAuthorizationFailure(.cancelled) { try cancelled.authorizeFile() }
        let unsupported = folder.appendingPathComponent("fixture.txt")
        try! Data().write(to: unsupported)
        let invalid = SourceCheckMediaFolderAuthorizationService(filePicker: FixedSourceCheckFilePicker(url: unsupported), bookmarkAccess: access, defaults: defaults)
        expectMediaAuthorizationFailure(.invalidFile) { try invalid.authorizeFile() }
        try! FileManager.default.removeItem(at: file)
        try! FileManager.default.createSymbolicLink(at: file, withDestinationURL: unsupported)
        expectMetadataFailure(.invalidFile) { try service.metadata(for: media.id) }
    }

    @MainActor
    private final class FixedSourceCheckFilePicker: SourceCheckMediaFilePicking {
        let url: URL?
        init(url: URL?) { self.url = url }
        func chooseFile() -> URL? { url }
    }

    @MainActor
    private static func testSelectedFileMetadata() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("fixture.wav")
        try! Data([1, 2]).write(to: file)
        let suite = "SourceCheckMetadata.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = folder
        let service = SourceCheckMediaFolderAuthorizationService(folderPicker: FixedSourceCheckFolderPicker(url: folder), bookmarkAccess: access, defaults: defaults)
        let id = try! service.authorizeFolder()[0].id
        let metadata = try! service.metadata(for: id)
        expect(metadata.size == 2, "metadata reports file size")
        expect(metadata.modifiedAt.timeIntervalSince1970 > 0, "metadata reports modification date")
        try! FileManager.default.removeItem(at: file)
        try! Data([1, 2, 3, 4]).write(to: file)
        expect(try! service.metadata(for: id).size == 4, "regular replacement at the authorized name is accepted")
        try! FileManager.default.removeItem(at: file)
        expectMetadataFailure(.missing) { try service.metadata(for: id) }
        try! FileManager.default.createSymbolicLink(at: file, withDestinationURL: folder.appendingPathComponent("elsewhere"))
        expectMetadataFailure(.invalidFile) { try service.metadata(for: id) }
        expectMetadataFailure(.staleSelection) { try service.metadata(for: "unknown") }
        var records = try! PropertyListSerialization.propertyList(from: defaults.data(forKey: SourceCheckMediaFolderAuthorizationService.storageKey)!, options: [], format: nil) as! [[String: Any]]
        records[0]["relativePath"] = "../outside.wav"
        defaults.set(try! PropertyListSerialization.data(fromPropertyList: records, format: .binary, options: 0), forKey: SourceCheckMediaFolderAuthorizationService.storageKey)
        expectMetadataFailure(.invalidFile) { try service.metadata(for: id) }
        records[0]["relativePath"] = "fixture.wav"
        defaults.set(try! PropertyListSerialization.data(fromPropertyList: records, format: .binary, options: 0), forKey: SourceCheckMediaFolderAuthorizationService.storageKey)
        var state = SourceCheckStateStore()
        state.recordAuthorizedMedia([SourceCheckAuthorizedMediaSummary(id: id, name: "fixture")])
        state.selectAuthorizedMedia(id: id)
        state.recordAuthorizedMedia([])
        state.recordMetadata(.success(metadata), for: id)
        expect(state.selectedMetadata == nil, "stale results cannot repopulate a removed selection")
        access.denyAccess = true
        expectMetadataFailure(.denied) { try service.metadata(for: id) }
        expect(access.acquiredURLs.count == access.releasedURLs.count, "all successful scope acquisitions are balanced")
    }

    @MainActor
    private static func testAuthorizedMediaScanFacts() {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("TestFixtures/SourceCheck/synthetic-tone.flac")
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("scan.flac")
        try! FileManager.default.copyItem(at: fixture, to: file)
        let defaultsName = "SourceCheckScan.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsName)!
        defer { defaults.removePersistentDomain(forName: defaultsName) }
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = file
        let service = SourceCheckMediaFolderAuthorizationService(
            filePicker: FixedSourceCheckFilePicker(url: file), bookmarkAccess: access, defaults: defaults
        )
        let media = try! service.authorizeFile()
        var state = SourceCheckStateStore()
        state.recordAuthorizedMedia([media])

        state.scanAuthorizedMedia(using: service)

        let facts = state.authorizedMediaFacts[media.id]
        expect(facts?.fileMetadata?.size == (try! FileManager.default.attributesOfItem(atPath: file.path)[.size] as? NSNumber)?.int64Value,
               "scanning displays the authorized file's real size")
        expect(facts?.flacStreamInfo?.sampleRate == 8_000 && facts?.flacStreamInfo?.bitsPerSample == 16,
               "scanning displays real FLAC stream facts")
        expect(facts?.status == "Metadatos leídos · FLAC", "scanned FLAC row reports its real scan status")
        expect(facts?.displayFolderName == folder.lastPathComponent,
               "scan retains only the authorized file's parent folder name for presentation")
        expect(facts?.fileExtension == "flac", "scan retains the real authorized file extension")
        expect(facts?.title == nil, "a filename is not presented as a proven tagged title")
        let encodedSnapshot = String(data: try! JSONEncoder().encode(state.makeSnapshot()), encoding: .utf8)!
        expect(!encodedSnapshot.contains(folder.lastPathComponent) && !encodedSnapshot.contains(folder.path),
               "presentation-only folder facts and absolute paths are excluded from snapshots")
        expect(state.selectedSpectrumColumns == nil, "library scan does not generate a spectrum preview")
    }

    @MainActor
    private static func testAuthorizedCommonAudioMetadata() {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("TestFixtures/SourceCheck/synthetic-tone.flac")
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("scan.flac")
        try! FileManager.default.copyItem(at: fixture, to: file)
        let defaultsName = "SourceCheckCommonMetadata.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: defaultsName)!
        defer { defaults.removePersistentDomain(forName: defaultsName) }
        let access = RecordingSourceCheckBookmarkAccess()
        access.resolvedURL = file
        let service = SourceCheckMediaFolderAuthorizationService(
            filePicker: FixedSourceCheckFilePicker(url: file), bookmarkAccess: access, defaults: defaults
        )
        let media = try! service.authorizeFile()

        let tags = try! service.commonAudioMetadata(for: media.id)

        expect(tags.title == nil, "untagged synthetic FLAC has no title")
        expect(tags.artist == nil, "untagged synthetic FLAC has no artist")
        expect(tags.album == nil, "untagged synthetic FLAC has no album")
        expect(tags.genre == nil, "untagged synthetic FLAC has no genre")
        expect(tags.year == nil, "untagged synthetic FLAC has no year")
        expect(tags.trackNumber == nil, "untagged synthetic FLAC has no track number")
        expect(tags.albumArtist == nil, "untagged synthetic FLAC has no album artist")
        expect(tags.composer == nil, "untagged synthetic FLAC has no composer")
        expect(tags.bpm == nil, "untagged synthetic FLAC has no BPM")
        expect(tags.vendor == nil, "untagged synthetic FLAC has no vendor tag")
        expect(access.acquiredURLs.count == access.releasedURLs.count, "common metadata loading balances authorized scope")
        expect(access.acquiredURLs.allSatisfy { $0 == file }, "common metadata loading resolves only the selected authorized URL")
    }

    @MainActor
    private static func expectMetadataFailure(_ expected: SourceCheckMetadataError, operation: () throws -> SourceCheckFileMetadata) {
        do { _ = try operation(); fatalError("expected metadata failure") }
        catch let error as SourceCheckMetadataError { expect(error == expected, "metadata failure must be typed") }
        catch { fatalError("unexpected metadata failure") }
    }

    private static func testWorkbenchCanOpenAndReturnFromSourceCheck() {
        var navigation = AnalysisWorkbenchNavigationState()
        expect(navigation.destination == .analysis, "the workbench must start on audio analysis")
        navigation.openSourceCheck()
        expect(navigation.destination == .sourceCheck, "the workbench must navigate to Source Check")
        navigation.openAnalysis()
        expect(navigation.destination == .analysis, "the workbench must return to audio analysis")
    }

    private static func testModesExposeSpekAndFakinTheFunk() {
        expect(SourceCheckMode.allCases == [.spek, .fakinTheFunk], "Source Check must expose the Spek and Fakin' The Funk modes")
    }

    private static func testFakinRowHover() {
        expect(SourceCheckRowHoverState.hoverOpacity > 0 && SourceCheckRowHoverState.hoverOpacity < SourceCheckRowHoverState.selectedOpacity, "hover must be visible and weaker than selection")
        var first = SourceCheckRowHoverState()
        let second = SourceCheckRowHoverState()
        expect(first.opacity(isSelected: false) == 0, "unhovered row must be clear")
        first.update(isHovering: true)
        expect(first.opacity(isSelected: false) == SourceCheckRowHoverState.hoverOpacity, "pointer enter must show hover")
        expect(second.opacity(isSelected: false) == 0, "hover must remain row-local")
        expect(first.opacity(isSelected: true) == SourceCheckRowHoverState.selectedOpacity, "selection must take precedence over hover")
        first.update(isHovering: false)
        expect(first.opacity(isSelected: false) == 0, "pointer exit must clear hover")
        expect(first.opacity(isSelected: true) == SourceCheckRowHoverState.selectedOpacity, "selection must survive pointer exit")
    }

    private static func testSourceCheckModeSelectionSwitchesBothWays() {
        var selection = SourceCheckModeSelection()
        expect(selection.selectedMode == .spek, "Source Check must default to Spek")
        selection.select(.fakinTheFunk)
        expect(selection.selectedMode == .fakinTheFunk, "the mode control must select Fakin' The Funk")
        selection.select(.spek)
        expect(selection.selectedMode == .spek, "the mode control must switch back to Spek")
    }

    private static func testMetadataContractHasThirtyFourColumns() {
        expect(SourceCheckColumn.allCases.count == 34, "Fakin' The Funk must match the 34-column reference contract")
        expect(SourceCheckColumn.title.label == "Título", "Fakin' The Funk exposes title")
        expect(SourceCheckColumn.actualDuration.label == "Duración real", "Fakin' The Funk exposes actual duration")
        expect(SourceCheckColumn.realBitrate.label == "Bitrate real", "Fakin' The Funk exposes real bitrate")
        expect(SourceCheckColumn.channelMode.label == "Modo de canal", "Fakin' The Funk exposes channel mode")
        let referenceColumns = [
            "Ruta", "Nombre y ruta", "Extensión", "Silencio", "Recorte", "Recorte máx.",
            "Género", "ReplayGain (canción)", "ReplayGain (álbum)", "Conductor", "Compositor",
            "Año", "N.º pista", "Artista álbum", "VBR", "Vendor", "BPM"
        ]
        let labels = SourceCheckColumn.allCases.map(\.label)
        expect(referenceColumns.allSatisfy(labels.contains), "the table must expose the selected historical Fakin columns")
        expect(Set(SourceCheckColumn.allCases.map(\.rawValue)).count == 34, "metadata column identifiers must be unique")
    }

    private static func testColumnWidthsAreBoundedAndIndependent() {
        var first = SourceCheckColumnWidths()
        let second = SourceCheckColumnWidths()
        first.setWidth(-100, for: .name)
        expect(first.width(for: .name) == SourceCheckColumn.name.minimumWidth, "column widths must clamp to their minimum")
        first.setWidth(10_000, for: .artist)
        expect(first.width(for: .artist) == SourceCheckColumn.artist.maximumWidth, "column widths must clamp to their maximum")
        first.setWidth(240, for: .album)
        expect(first.width(for: .album) == 240, "valid width changes should be retained")
        expect(second.width(for: .album) == SourceCheckColumn.album.defaultWidth, "column width state must be isolated between libraries")
    }

    private static func testFolderSidebarUsesSpanishSyntheticDemoFolders() {
        expect(
            SourceCheckFolder.allCases.map(\.label) == ["Toda la música", "Música", "House", "Techno", "Descargas"],
            "the persistent folder sidebar must expose the Spanish synthetic demo folders"
        )
    }

    private static func testFolderSidebarStartsWithAllMusicSelectedAndCanSelectFolder() {
        var navigation = SourceCheckFolderNavigation()
        expect(navigation.selectedFolder == .allMusic, "the folder sidebar must start with all music selected")
        navigation.select(.house)
        expect(navigation.selectedFolder == .house, "selecting a demo folder must update the persistent sidebar selection")
    }

    private static func testFolderSelectionScopesTracksToSelectedFolder() {
        var navigation = SourceCheckFolderNavigation()
        navigation.select(.house)
        expect(navigation.includes(trackFolder: "Música/House"), "the selected folder must include its demo tracks")
        expect(!navigation.includes(trackFolder: "Música/Techno"), "the selected folder must exclude tracks from other folders")
        navigation.select(.music)
        expect(navigation.includes(trackFolder: "Música/Techno"), "the music root must include nested demo folders")
        expect(!navigation.includes(trackFolder: "Descargas"), "the music root must exclude the downloads demo folder")
    }

    private static func testAgentControlFolderAuthorizationUsesVersionedExistingCommand() {
        let request = SourceCheckAgentControlFolderAuthorization.makeRequest()
        let fields = try! JSONSerialization.jsonObject(with: request) as! [String: Any]

        expect(fields["version"] as? Int == 1, "the native Source Check bridge must use Agent Control protocol version 1")
        expect(fields["command"] as? String == "media.authorize_folder", "the bridge must reuse the existing folder authorization command")
        expect(Set(fields.keys) == ["version", "command"], "folder authorization must not add undocumented request fields")
        expect(SourceCheckAgentControlFolderAuthorization.timeoutSeconds == 120, "folder authorization must retain the API's documented 120-second picker timeout")
    }

    private static func testAgentControlFolderAuthorizationDecodesOnlyAuthorizedMediaSummaries() {
        let response = #"{"version":1,"status":"completed","media":[{"id":"media-1","name":"Synthetic Track"}]}"#.data(using: .utf8)!
        let media = try! SourceCheckAgentControlFolderAuthorization.decodeResponse(response)

        expect(media == [SourceCheckAuthorizedMediaSummary(id: "media-1", name: "Synthetic Track")], "the bridge must decode only the existing API's authorized media summaries")
        expect(media.first?.id != "folder-1", "authorized media IDs must not be misrepresented as selected folder IDs")
    }

    private static func testAgentControlFolderAuthorizationPreservesRemoteAndProtocolErrors() {
        let unauthorized = #"{"version":1,"status":"unauthorized"}"#.data(using: .utf8)!
        let cancelled = #"{"version":1,"status":"cancelled"}"#.data(using: .utf8)!
        let unavailable = #"{"version":1,"status":"unavailable"}"#.data(using: .utf8)!
        let unsupportedVersion = #"{"version":2,"status":"completed","media":[]}"#.data(using: .utf8)!

        expectFailure(.remoteStatus("unauthorized"), from: unauthorized)
        expectFailure(.remoteStatus("cancelled"), from: cancelled)
        expectFailure(.remoteStatus("unavailable"), from: unavailable)
        expectFailure(.unsupportedVersion, from: unsupportedVersion)
    }

    @MainActor
    private static func testAgentControlClientUsesTheExistingAuthorizationPathAndTimeout() {
        let response = #"{"version":1,"status":"completed","media":[]}"#.data(using: .utf8)!
        let transport = RecordingSourceCheckTransport(response: response)
        let client = SourceCheckAgentControlClient(transport: transport)
        _ = try! client.authorizeFolder()

        let fields = try! JSONSerialization.jsonObject(with: transport.request!) as! [String: Any]
        expect(fields["command"] as? String == "media.authorize_folder", "the client must call the existing Agent Control folder authorization operation")
        expect(transport.timeoutSeconds == 120, "the client must pass the API's picker timeout to its transport")

        let failureTransport = RecordingSourceCheckTransport(error: TestTransportError.timedOut)
        do {
            _ = try SourceCheckAgentControlClient(transport: failureTransport).authorizeFolder()
            fatalError("transport timeouts must not be hidden as an empty authorized-media result")
        } catch let error as TestTransportError {
            expect(error == .timedOut, "transport errors must propagate unchanged")
        } catch {
            fatalError("expected the original transport timeout, got \(error)")
        }
    }

    @MainActor
    private static func testFolderAuthorizationUsesAnInProcessProtocolWithoutPlaybackDependencies() {
        let response = #"{"version":1,"status":"completed","media":[{"id":"media-2","name":"Local Track"}]}"#.data(using: .utf8)!
        let transport = RecordingSourceCheckTransport(response: response)
        let authorizer: any SourceCheckFolderAuthorizing = SourceCheckAgentControlClient(transport: transport)

        let media = try! authorizer.authorizeFolder()

        expect(media == [SourceCheckAuthorizedMediaSummary(id: "media-2", name: "Local Track")], "the in-process folder authorization protocol must return authorized media without requiring playback or window-control dependencies")
    }

    @MainActor
    private static func testMediaOnlyAuthorizerUsesInProcessAuthorizationAndPersistsAPICompatibleRecords() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try! Data().write(to: folder.appendingPathComponent("Demo Track.wav"))
        try! Data().write(to: folder.appendingPathComponent("notes.txt"))

        let suiteName = "SourceCheckTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let bookmarkAccess = RecordingSourceCheckBookmarkAccess()
        let authorizer: any SourceCheckFolderAuthorizing = SourceCheckMediaFolderAuthorizationService(
            folderPicker: FixedSourceCheckFolderPicker(url: folder),
            bookmarkAccess: bookmarkAccess,
            defaults: defaults
        )

        let media = try! authorizer.authorizeFolder()

        expect(media.count == 1 && media[0].name == "Demo Track", "the in-process authorizer must return actual supported media from the chosen folder")
        expect(bookmarkAccess.acquiredURLs == [folder] && bookmarkAccess.releasedURLs == [folder], "folder access must be scoped and released around authorization")
        let stored = try! PropertyListSerialization.propertyList(from: defaults.data(forKey: SourceCheckMediaFolderAuthorizationService.storageKey)!, options: [], format: nil) as! [[String: Any]]
        expect(stored.count == 1, "only supported media files must be persisted in the Agent Control authorization store")
        expect(Set(stored[0].keys) == ["id", "folderBookmark", "relativePath", "name"], "persisted records must match the existing Agent Control media bookmark schema")
        expect(stored[0]["relativePath"] as? String == "Demo Track.wav", "the API-compatible record must store a folder-relative filename, not an absolute path")
        expect(stored[0]["folderBookmark"] as? Data == bookmarkAccess.bookmark, "the authorization record must retain the security-scoped folder bookmark")
    }

    @MainActor
    private static func testMediaOnlyAuthorizerPreservesTypedUnavailableAndAuthorizationFailures() {
        let cancelled = SourceCheckMediaFolderAuthorizationService(
            folderPicker: FixedSourceCheckFolderPicker(url: nil),
            bookmarkAccess: RecordingSourceCheckBookmarkAccess()
        )
        expectMediaAuthorizationFailure(.cancelled) { try cancelled.authorizeFolder() }

        let denied = SourceCheckMediaFolderAuthorizationService(
            folderPicker: FixedSourceCheckFolderPicker(url: FileManager.default.temporaryDirectory),
            bookmarkAccess: RecordingSourceCheckBookmarkAccess(beginAccessError: .unauthorized)
        )
        expectMediaAuthorizationFailure(.unauthorized) { try denied.authorizeFolder() }

        let unavailable = SourceCheckMediaFolderAuthorizationService(
            folderPicker: FixedSourceCheckFolderPicker(url: FileManager.default.temporaryDirectory),
            bookmarkAccess: RecordingSourceCheckBookmarkAccess(bookmarkError: .unavailable)
        )
        expectMediaAuthorizationFailure(.unavailable) { try unavailable.authorizeFolder() }
    }

    private static func testSharedStateStoreProducesBoundedSerializableSnapshot() {
        var store = SourceCheckStateStore()
        store.selectMode(.fakinTheFunk)
        store.selectSyntheticFolder(.house)
        store.recordAuthorizedMedia([SourceCheckAuthorizedMediaSummary(id: "media-1", name: "Authorized Track")])
        expect(store.visibleAuthorizedMedia() == store.authorizedMedia, "authorized summaries must remain visible under the shared query")
        store.setSearchQuery("after the signal")

        let snapshot = try! store.makeSnapshot()
        expect(snapshot.mode == .fakinTheFunk, "the shared snapshot must expose the current Source Check mode")
        expect(snapshot.selectedSyntheticFolder == .house, "the shared snapshot must expose the selected synthetic folder")
        expect(snapshot.searchQuery == "after the signal", "the shared snapshot must expose the current library search query")
        expect(snapshot.authorizedMedia == [SourceCheckAuthorizedMediaSummary(id: "media-1", name: "Authorized Track")], "the shared snapshot must expose authorized media summaries")
        expect(snapshot.syntheticQualityProvenance == .syntheticDemo, "quality values must carry explicit synthetic provenance")
        expect(snapshot.authorizedMediaProvenance == .authorizedMediaSummaries, "authorized rows must carry explicit authorization-summary provenance")

        store.setSearchQuery("missing")
        expect(store.visibleAuthorizedMedia().isEmpty, "the shared search query must filter authorized summaries without changing synthetic demo data")

        let encoded = try! JSONEncoder().encode(snapshot)
        expect(encoded.count <= SourceCheckStateSnapshot.maximumEncodedByteCount, "the shared state snapshot must have a bounded encoded size")
        let decoded = try! SourceCheckStateSnapshot.decode(from: encoded)
        expect(decoded == snapshot, "the shared Source Check snapshot must round-trip through Codable")

        let oversized = Data(repeating: 0x20, count: SourceCheckStateSnapshot.maximumEncodedByteCount + 1)
        do {
            _ = try SourceCheckStateSnapshot.decode(from: oversized)
            fatalError("the snapshot decoder must reject input exceeding its byte bound")
        } catch let error as SourceCheckStateSnapshotError {
            expect(error == .snapshotTooLarge, "oversized snapshots must return an explicit bounded-state error")
        } catch {
            fatalError("expected the bounded snapshot error, got \(error)")
        }
    }

    private static func testLifecycleOwnedStateIsSharedBySourceCheckAndStatusDispatcher() {
        let stateOwner = SourceCheckStateOwner()
        let sourceCheckView = SourceCheckView(stateOwner: stateOwner)
        let dispatcher = AgentControlStatusDispatcher(stateOwner: stateOwner)

        stateOwner.selectMode(.fakinTheFunk)
        stateOwner.selectSyntheticFolder(.house)
        stateOwner.setSearchQuery("night")
        stateOwner.recordAuthorizedMedia([
            SourceCheckAuthorizedMediaSummary(id: "media-shared", name: "Night Signal.wav")
        ])

        expect(sourceCheckView.stateOwner === stateOwner, "the SwiftUI view must receive the app-lifecycle state owner instance")
        expect(sourceCheckView.stateOwner.stateStore.mode == .fakinTheFunk, "the SwiftUI view must observe mode changes on the shared owner")
        expect(sourceCheckView.stateOwner.stateStore.searchQuery == "night", "the SwiftUI view must observe search changes on the shared owner")

        let response = dispatcher.handle(#"{"version":1,"command":"app.get_status"}"#.data(using: .utf8)!)
        let decoded = try! JSONSerialization.jsonObject(with: response) as! [String: Any]
        let snapshotFields = decoded["snapshot"] as! [String: Any]
        let sourceCheckFields = snapshotFields["sourceCheck"] as! [String: Any]
        let snapshotData = try! JSONSerialization.data(withJSONObject: sourceCheckFields)
        let snapshot = try! SourceCheckStateSnapshot.decode(from: snapshotData)

        expect(snapshot.mode == .fakinTheFunk, "the status dispatcher must read the latest mode from the shared owner")
        expect(snapshot.selectedSyntheticFolder == .house, "the status dispatcher must read the latest folder from the shared owner")
        expect(snapshot.searchQuery == "night", "the status dispatcher must read the latest search query from the shared owner")
        expect(snapshot.authorizedMedia == [SourceCheckAuthorizedMediaSummary(id: "media-shared", name: "Night Signal.wav")], "the status dispatcher must read the latest authorized summaries from the shared owner")
    }

    private static func testStatusAdapterPreservesExistingAgentControlV1Response() {
        let response = makeAgentControlStatusFixture()
        let baseline = try! JSONSerialization.jsonObject(with: response) as! [String: Any]
        let baselineSnapshot = baseline["snapshot"] as! [String: Any]
        var state = SourceCheckStateStore()
        state.selectMode(.fakinTheFunk)
        state.setSearchQuery("night drive")

        let adapted = try! SourceCheckStatusResponseAdapter.addingSourceCheckSnapshot(to: response, state: state)
        let result = try! JSONSerialization.jsonObject(with: adapted) as! [String: Any]
        let resultSnapshot = result["snapshot"] as! [String: Any]

        expect(result["version"] as? Int == 1, "the Source Check adapter must preserve Agent Control protocol version 1")
        expect(result["status"] as? String == "completed", "the Source Check adapter must preserve the completed status")
        for key in ["loaded", "mediaName", "transport", "positionSeconds", "durationSeconds", "selection", "errorCode"] {
            expect(
                NSDictionary(dictionary: ["value": resultSnapshot[key] ?? NSNull()])
                    .isEqual(to: ["value": baselineSnapshot[key] ?? NSNull()]),
                "the Source Check adapter must preserve existing playback status field \(key)"
            )
        }
        expect(resultSnapshot["sourceCheck"] != nil, "the compatible status snapshot must include Source Check state")
    }

    private static func testStatusAdapterIncludesBoundedSourceCheckSnapshotWithoutPaths() {
        let response = makeAgentControlStatusFixture()
        var state = SourceCheckStateStore()
        state.selectMode(.fakinTheFunk)
        state.selectSyntheticFolder(.house)
        state.setSearchQuery("authorized song")
        state.recordAuthorizedMedia([
            SourceCheckAuthorizedMediaSummary(id: "authorized-id", name: "Authorized Song")
        ])

        let adapted = try! SourceCheckStatusResponseAdapter.addingSourceCheckSnapshot(to: response, state: state)
        let object = try! JSONSerialization.jsonObject(with: adapted) as! [String: Any]
        let responseSnapshot = object["snapshot"] as! [String: Any]
        let sourceCheckObject = responseSnapshot["sourceCheck"] as! [String: Any]
        let sourceCheckData = try! JSONSerialization.data(withJSONObject: sourceCheckObject)
        let decoded = try! SourceCheckStateSnapshot.decode(from: sourceCheckData)
        let serialized = String(data: adapted, encoding: .utf8)!

        expect(adapted.count <= SourceCheckStatusResponseAdapter.maximumEncodedResponseByteCount, "the decorated status response must stay within the shared byte bound")
        expect(decoded.mode == .fakinTheFunk, "the Agent Control snapshot must carry the current Source Check mode")
        expect(decoded.selectedSyntheticFolder == .house, "the Agent Control snapshot must preserve the selected synthetic folder")
        expect(decoded.authorizedMedia == [SourceCheckAuthorizedMediaSummary(id: "authorized-id", name: "Authorized Song")], "the Agent Control snapshot must carry authorized media summaries")
        expect(decoded.authorizedMediaProvenance == .authorizedMediaSummaries, "authorized media provenance must remain explicit")
        expect(!serialized.contains("/Users/") && !serialized.contains("/Music/"), "the status response must not disclose media folder paths")
        expect(!containsPathOrBookmarkField(object), "the status response must not expose path or bookmark fields")
    }

    private static func testStatusAdapterRejectsIncompatibleAgentControlResponse() {
        var state = SourceCheckStateStore()
        let wrongStatus = #"{"version":1,"status":"unauthorized","snapshot":{}}"#.data(using: .utf8)!
        let malformed = #"{"version":2,"status":"completed","snapshot":{}}"#.data(using: .utf8)!

        expectStatusAdapterFailure(.incompatibleStatusResponse, from: wrongStatus, state: state)
        expectStatusAdapterFailure(.incompatibleStatusResponse, from: malformed, state: state)
        state.recordAuthorizedMedia((0..<2048).map {
            SourceCheckAuthorizedMediaSummary(id: "id-\($0)", name: String(repeating: "x", count: 1024))
        })
        expectStatusAdapterFailure(.snapshotTooLarge, from: makeAgentControlStatusFixture(), state: state)
    }

    private static func testStatusDispatcherProducesExistingV1StatusEnvelope() {
        var state = SourceCheckStateStore()
        state.selectMode(.fakinTheFunk)
        state.selectSyntheticFolder(.house)
        state.setSearchQuery("late night")
        state.recordAuthorizedMedia([
            SourceCheckAuthorizedMediaSummary(id: "media-42", name: "Late Night.wav")
        ])
        let sourceCheckSnapshot = try! state.makeSnapshot()
        let existingSnapshot: [String: Any] = [
            "loaded": true,
            "mediaName": "Current Track.wav",
            "transport": ["isPlaying": false],
            "positionSeconds": NSNull(),
            "durationSeconds": 183.5,
            "selection": NSNull(),
            "errorCode": NSNull()
        ]
        let dispatcher = AgentControlStatusDispatcher(
            sourceCheckSnapshotProvider: { sourceCheckSnapshot },
            existingSnapshotProvider: { existingSnapshot }
        )

        let response = dispatcher.handle(#"{"version":1,"command":"app.get_status"}"#.data(using: .utf8)!)
        let decoded = try! JSONSerialization.jsonObject(with: response) as! [String: Any]
        let snapshot = decoded["snapshot"] as! [String: Any]
        let sourceCheckFields = snapshot["sourceCheck"] as! [String: Any]
        let sourceCheckData = try! JSONSerialization.data(withJSONObject: sourceCheckFields)
        let sourceCheck = try! SourceCheckStateSnapshot.decode(from: sourceCheckData)

        expect(decoded["version"] as? Int == 1, "the pure status dispatcher must return Agent Control protocol v1")
        expect(decoded["status"] as? String == "completed", "a valid app.get_status request must complete")
        expect(snapshot["loaded"] as? Bool == true, "the pure dispatcher must retain the existing status snapshot fields")
        expect(snapshot["mediaName"] as? String == "Current Track.wav", "the pure dispatcher must retain the existing media name")
        expect(sourceCheck.mode == .fakinTheFunk, "the dispatched Source Check snapshot must reflect the provider state")
        expect(sourceCheck.selectedSyntheticFolder == .house, "the dispatched snapshot must preserve the selected synthetic folder")
        expect(sourceCheck.syntheticQualityProvenance == .syntheticDemo, "synthetic quality provenance must be retained")
        expect(sourceCheck.authorizedMedia == [SourceCheckAuthorizedMediaSummary(id: "media-42", name: "Late Night.wav")], "authorized media summaries must be retained")
        expect(sourceCheck.authorizedMediaProvenance == .authorizedMediaSummaries, "authorized-media provenance must be retained")
        expect(response.count <= AgentControlStatusDispatcher.maximumEncodedResponseByteCount, "the dispatched response must respect the shared size bound")
    }

    private static func testStatusDispatcherRejectsInvalidRequestsWithoutCallingProviders() {
        var providerCalled = false
        let snapshot = try! SourceCheckStateStore().makeSnapshot()
        let dispatcher = AgentControlStatusDispatcher(sourceCheckSnapshotProvider: {
            providerCalled = true
            return snapshot
        })
        let invalidRequests = [
            Data(#"{"version":2,"command":"app.get_status"}"#.utf8),
            Data(#"{"version":1,"command":"playback.play"}"#.utf8),
            Data(#"{"version":1,"command":"app.get_status","extra":true}"#.utf8),
            Data(repeating: 0x20, count: AgentControlStatusDispatcher.maximumRequestByteCount + 1)
        ]

        let responses = invalidRequests.map(dispatcher.handle)
        expect(responseStatus(responses[0]) == "unsupported", "unsupported request versions must be rejected")
        expect(responseStatus(responses[1]) == "unsupported", "commands outside app.get_status must be rejected")
        expect(responseStatus(responses[2]) == "invalid_argument", "unexpected request fields must be rejected")
        expect(responseStatus(responses[3]) == "invalid_argument", "oversized requests must be rejected")
        expect(!providerCalled, "invalid requests must not evaluate the Source Check state provider")
    }

    private static func testStatusDispatcherBoundsResponsesAndRejectsPathOrBookmarkData() {
        let oversizedSnapshot = SourceCheckStateSnapshot(
            mode: .fakinTheFunk,
            selectedSyntheticFolder: .allMusic,
            searchQuery: "",
            authorizedMedia: (0..<2048).map {
                SourceCheckAuthorizedMediaSummary(id: "media-\($0)", name: String(repeating: "x", count: 1024))
            }
        )
        let oversizedDispatcher = AgentControlStatusDispatcher(sourceCheckSnapshotProvider: { oversizedSnapshot })
        let request = Data(#"{"version":1,"command":"app.get_status"}"#.utf8)
        let oversizedResponse = oversizedDispatcher.handle(request)
        expect(responseStatus(oversizedResponse) == "unavailable", "a source snapshot exceeding the response limit must fail closed")
        expect(oversizedResponse.count <= AgentControlStatusDispatcher.maximumEncodedResponseByteCount, "even failure responses must stay within the response limit")

        let pathSnapshot = SourceCheckStateSnapshot(
            mode: .fakinTheFunk,
            selectedSyntheticFolder: .allMusic,
            searchQuery: "",
            authorizedMedia: [SourceCheckAuthorizedMediaSummary(id: "media-safe", name: "/Users/private/Music/Track.wav")]
        )
        let pathDispatcher = AgentControlStatusDispatcher(
            sourceCheckSnapshotProvider: { pathSnapshot },
            existingSnapshotProvider: { ["bookmarkData": "private-bookmark"] }
        )
        let pathResponse = pathDispatcher.handle(request)
        let pathText = String(data: pathResponse, encoding: .utf8) ?? ""
        expect(responseStatus(pathResponse) == "unavailable", "path-like snapshot values and bookmark fields must be rejected")
        expect(!pathText.contains("/Users/private") && !pathText.contains("private-bookmark"), "failure responses must not leak paths or bookmarks")
    }

    private static func responseStatus(_ data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data),
              let fields = object as? [String: Any] else { return nil }
        return fields["status"] as? String
    }

    private static func makeAgentControlStatusFixture() -> Data {
        let playbackSnapshot: [String: Any] = [
            "loaded": false,
            "mediaName": NSNull(),
            "transport": ["isPlaying": false],
            "positionSeconds": NSNull(),
            "durationSeconds": NSNull(),
            "selection": NSNull(),
            "errorCode": NSNull()
        ]
        return try! JSONSerialization.data(withJSONObject: [
            "version": 1,
            "status": "completed",
            "snapshot": playbackSnapshot
        ])
    }

    private static func containsPathOrBookmarkField(_ value: Any) -> Bool {
        if let object = value as? [String: Any] {
            return object.contains { key, nested in
                let normalized = key.lowercased()
                return normalized.contains("path") || normalized.contains("bookmark")
                    || containsPathOrBookmarkField(nested)
            }
        }
        if let values = value as? [Any] {
            return values.contains(where: containsPathOrBookmarkField)
        }
        return false
    }

    private static func expectStatusAdapterFailure(
        _ expected: SourceCheckStatusResponseAdapter.Error,
        from response: Data,
        state: SourceCheckStateStore
    ) {
        do {
            _ = try SourceCheckStatusResponseAdapter.addingSourceCheckSnapshot(to: response, state: state)
            fatalError("expected Source Check status adapter to fail with \(expected)")
        } catch let error as SourceCheckStatusResponseAdapter.Error {
            expect(error == expected, "status adapter failures must retain their typed reason")
        } catch {
            fatalError("expected a typed status adapter error, got \(error)")
        }
    }

    private enum TestTransportError: Swift.Error, Equatable {
        case timedOut
    }

    private final class RecordingSourceCheckTransport: SourceCheckAgentControlTransport {
        let response: Data?
        let error: TestTransportError?
        private(set) var request: Data?
        private(set) var timeoutSeconds: Int?

        init(response: Data) {
            self.response = response
            error = nil
        }

        init(error: TestTransportError) {
            response = nil
            self.error = error
        }

        func send(request: Data, timeoutSeconds: Int) throws -> Data {
            self.request = request
            self.timeoutSeconds = timeoutSeconds
            if let error { throw error }
            return response!
        }
    }

    @MainActor
    private final class FixedSourceCheckFolderPicker: SourceCheckMediaFolderPicking {
        private let url: URL?
        init(url: URL?) { self.url = url }
        func chooseFolder() -> URL? { url }
    }

    @MainActor
    private final class RecordingSourceCheckBookmarkAccess: SourceCheckMediaBookmarkAccessing {
        let bookmark = Data("fixture-bookmark".utf8)
        private(set) var bookmarkedURLs: [URL] = []
        private(set) var readOnlyBookmarkRequests = 0
        var resolvedURL: URL?
        var denyAccess = false
        func resolveBookmark(_ data: Data) throws -> URL { guard let resolvedURL else { throw SourceCheckMediaAuthorizationError.unavailable }; return resolvedURL }
        let beginAccessError: SourceCheckMediaAuthorizationError?
        let bookmarkError: SourceCheckMediaAuthorizationError?
        private(set) var acquiredURLs: [URL] = []
        private(set) var releasedURLs: [URL] = []

        init(
            beginAccessError: SourceCheckMediaAuthorizationError? = nil,
            bookmarkError: SourceCheckMediaAuthorizationError? = nil
        ) {
            self.beginAccessError = beginAccessError
            self.bookmarkError = bookmarkError
        }

        func beginAccess(to url: URL) throws {
            if denyAccess { throw SourceCheckMediaAuthorizationError.unauthorized }
            if let beginAccessError { throw beginAccessError }
            acquiredURLs.append(url)
        }
        func endAccess(to url: URL) { releasedURLs.append(url) }
        func createReadOnlyBookmark(for url: URL) throws -> Data {
            readOnlyBookmarkRequests += 1
            return try createBookmark(for: url)
        }
        func createBookmark(for url: URL) throws -> Data {
            bookmarkedURLs.append(url)
            if let bookmarkError { throw bookmarkError }
            return bookmark
        }
    }

    @MainActor
    private static func expectMediaAuthorizationFailure(
        _ expected: SourceCheckMediaAuthorizationError,
        operation: () throws -> Any
    ) {
        do {
            _ = try operation()
            fatalError("expected media folder authorization to fail with \(expected)")
        } catch let error as SourceCheckMediaAuthorizationError {
            expect(error == expected, "media authorization failures must preserve their typed in-process response")
        } catch {
            fatalError("expected a typed media authorization failure, got \(error)")
        }
    }

    private static func expectFailure(
        _ expected: SourceCheckAgentControlFolderAuthorization.Error,
        from response: Data
    ) {
        do {
            _ = try SourceCheckAgentControlFolderAuthorization.decodeResponse(response)
            fatalError("expected Agent Control folder authorization to fail with \(expected)")
        } catch let error as SourceCheckAgentControlFolderAuthorization.Error {
            expect(error == expected, "Agent Control failures must retain their typed status")
        } catch {
            fatalError("expected a typed Agent Control failure, got \(error)")
        }
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else { fatalError(message) }
    }
}
