import Foundation

@main
enum SourceCheckTests {
    @MainActor
    static func main() {
        testWorkbenchCanOpenAndReturnFromSourceCheck()
        testModesExposeSpekAndFakinTheFunk()
        testSourceCheckModeSelectionSwitchesBothWays()
        testMetadataContractHasFourteenColumns()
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

    private static func testSourceCheckModeSelectionSwitchesBothWays() {
        var selection = SourceCheckModeSelection()
        expect(selection.selectedMode == .spek, "Source Check must default to Spek")
        selection.select(.fakinTheFunk)
        expect(selection.selectedMode == .fakinTheFunk, "the mode control must select Fakin' The Funk")
        selection.select(.spek)
        expect(selection.selectedMode == .spek, "the mode control must switch back to Spek")
    }

    private static func testMetadataContractHasFourteenColumns() {
        expect(SourceCheckColumn.allCases.count == 14, "Fakin' The Funk must expose exactly fourteen metadata columns")
        expect(Set(SourceCheckColumn.allCases.map(\.rawValue)).count == 14, "metadata column identifiers must be unique")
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
            if let beginAccessError { throw beginAccessError }
            acquiredURLs.append(url)
        }
        func endAccess(to url: URL) { releasedURLs.append(url) }
        func createBookmark(for url: URL) throws -> Data {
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
