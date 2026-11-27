import Foundation
import SwiftUI

struct SourceCheckAuthorizedMediaSummary: Codable, Equatable {
    let id: String
    let name: String
}

enum SourceCheckDataProvenance: String, Codable {
    case syntheticDemo
    case authorizedMediaSummaries
}

enum SourceCheckStateSnapshotError: Swift.Error, Equatable {
    case unsupportedVersion(Int)
    case snapshotTooLarge
    case invalidSnapshot
}

struct SourceCheckStateSnapshot: Codable, Equatable {
    static let currentVersion = 1
    static let maximumEncodedByteCount = 256 * 1024
    private static let maximumSearchQueryByteCount = 4096
    private static let maximumAuthorizedMediaCount = 2048
    private static let maximumMediaIDByteCount = 64
    private static let maximumMediaNameByteCount = 1024

    let contractVersion: Int
    let mode: SourceCheckMode
    let selectedSyntheticFolder: SourceCheckFolder
    let searchQuery: String
    let authorizedMedia: [SourceCheckAuthorizedMediaSummary]
    let syntheticQualityProvenance: SourceCheckDataProvenance
    let authorizedMediaProvenance: SourceCheckDataProvenance

    init(
        contractVersion: Int = Self.currentVersion,
        mode: SourceCheckMode,
        selectedSyntheticFolder: SourceCheckFolder,
        searchQuery: String,
        authorizedMedia: [SourceCheckAuthorizedMediaSummary],
        syntheticQualityProvenance: SourceCheckDataProvenance = .syntheticDemo,
        authorizedMediaProvenance: SourceCheckDataProvenance = .authorizedMediaSummaries
    ) {
        self.contractVersion = contractVersion
        self.mode = mode
        self.selectedSyntheticFolder = selectedSyntheticFolder
        self.searchQuery = searchQuery
        self.authorizedMedia = authorizedMedia
        self.syntheticQualityProvenance = syntheticQualityProvenance
        self.authorizedMediaProvenance = authorizedMediaProvenance
    }

    private enum CodingKeys: String, CodingKey {
        case contractVersion, mode, selectedSyntheticFolder, searchQuery, authorizedMedia
        case syntheticQualityProvenance, authorizedMediaProvenance
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let version = try values.decode(Int.self, forKey: .contractVersion)
        guard version == Self.currentVersion else {
            throw SourceCheckStateSnapshotError.unsupportedVersion(version)
        }
        contractVersion = version
        mode = try values.decode(SourceCheckMode.self, forKey: .mode)
        selectedSyntheticFolder = try values.decode(SourceCheckFolder.self, forKey: .selectedSyntheticFolder)
        searchQuery = try values.decode(String.self, forKey: .searchQuery)
        authorizedMedia = try values.decode([SourceCheckAuthorizedMediaSummary].self, forKey: .authorizedMedia)
        syntheticQualityProvenance = try values.decode(SourceCheckDataProvenance.self, forKey: .syntheticQualityProvenance)
        authorizedMediaProvenance = try values.decode(SourceCheckDataProvenance.self, forKey: .authorizedMediaProvenance)
        guard Self.isValid(self) else { throw SourceCheckStateSnapshotError.invalidSnapshot }
    }

    static func decode(from data: Data) throws -> Self {
        guard data.count <= maximumEncodedByteCount else {
            throw SourceCheckStateSnapshotError.snapshotTooLarge
        }
        return try JSONDecoder().decode(Self.self, from: data)
    }

    static func isValid(_ snapshot: Self) -> Bool {
        snapshot.searchQuery.utf8.count <= maximumSearchQueryByteCount
            && snapshot.authorizedMedia.count <= maximumAuthorizedMediaCount
            && snapshot.authorizedMedia.allSatisfy {
                !$0.id.isEmpty && $0.id.utf8.count <= maximumMediaIDByteCount
                    && !$0.name.isEmpty && $0.name.utf8.count <= maximumMediaNameByteCount
            }
            && snapshot.syntheticQualityProvenance == .syntheticDemo
            && snapshot.authorizedMediaProvenance == .authorizedMediaSummaries
    }
}

struct SourceCheckStateStore {
    private(set) var mode: SourceCheckMode
    private(set) var selectedSyntheticFolder: SourceCheckFolder
    private(set) var searchQuery: String
    private(set) var authorizedMedia: [SourceCheckAuthorizedMediaSummary]
    private(set) var authorizedMediaFacts: [String: SourceCheckAuthorizedMediaFacts]
    private(set) var selectedSyntheticTrackID: String? = "After the Signal.wav"
    private(set) var selectedAuthorizedMediaID: String?
    private(set) var selectedMetadata: SourceCheckFileMetadata?
    private(set) var selectedMetadataError: SourceCheckMetadataError?
    private(set) var selectedFLACStreamInfo: SourceCheckFLACStreamInfo?
    private(set) var selectedFLACStreamError: SourceCheckMetadataError?
    private(set) var selectedSpectrumMeasurement: SourceCheckSpectrumMeasurement?
    private(set) var selectedSpectrumColumns: [[Float]]?
    private(set) var selectedSpectrumError: SourceCheckMetadataError?
    private(set) var isAnalyzingSelectedMedia = false
    private var spectrumRequest: UUID?

    var selectedSyntheticTrack: DemoTrack? { SourceCheckDemoLibrary.tracks.first { $0.id == selectedSyntheticTrackID } }

    var compactSourceFacts: String {
        if selectedAuthorizedMedia != nil {
            guard let info = selectedFLACStreamInfo else {
                return "Tipo desconocido · profundidad desconocida · muestreo desconocido · canales desconocidos · duración desconocida" + (selectedFLACStreamError.map { " · \($0.message)" } ?? " · sin analizar")
            }
            let duration = info.totalSamples == 0 ? "duración desconocida" : String(format: "%.2f s", Double(info.totalSamples) / Double(info.sampleRate))
            return "FLAC · \(info.bitsPerSample) bits · \(info.sampleRate) Hz · \(info.channels) canal(es) · \(duration) · cabecera sin verificar audio"
        }
        guard let track = selectedSyntheticTrack else { return "Demo sintética · datos desconocidos" }
        return "Demo sintética · \(track.codec) · \(track.bitDepth) · \(track.sampleRate) · \(track.channels) · \(track.duration)"
    }

    func visibleSyntheticTracks(qualityFilter: SourceCheckQualityFilter = .all) -> [DemoTrack] {
        SourceCheckDemoLibrary.tracks.filter { track in
            qualityFilter.includes(track.quality) && selectedSyntheticFolder.contains(trackFolder: track.folder) && (searchQuery.isEmpty || "\(track.id) \(track.artist) \(track.album)".localizedCaseInsensitiveContains(searchQuery))
        }
    }

    mutating func selectSyntheticTrack(id: String) {
        guard SourceCheckDemoLibrary.tracks.contains(where: { $0.id == id }) else { return }
        selectedSyntheticTrackID = id
        selectedAuthorizedMediaID = nil
        selectedMetadata = nil
        selectedMetadataError = nil
        selectedFLACStreamInfo = nil
        selectedFLACStreamError = nil
        selectedSpectrumMeasurement = nil
        selectedSpectrumColumns = nil
        selectedSpectrumError = nil
        isAnalyzingSelectedMedia = false
        spectrumRequest = nil
    }

    var selectedAuthorizedMedia: SourceCheckAuthorizedMediaSummary? {
        authorizedMedia.first { $0.id == selectedAuthorizedMediaID }
    }

    var selectedMediaStatus: String? {
        selectedAuthorizedMedia == nil ? nil : "Archivo seleccionado, sin analizar"
    }

    init() {
        mode = .spek
        selectedSyntheticFolder = .allMusic
        searchQuery = ""
        authorizedMedia = []
        authorizedMediaFacts = [:]
        selectedAuthorizedMediaID = nil
    }

    mutating func selectMode(_ mode: SourceCheckMode) {
        self.mode = mode
    }

    mutating func selectSyntheticFolder(_ folder: SourceCheckFolder) {
        selectedSyntheticFolder = folder
    }

    mutating func setSearchQuery(_ query: String) {
        searchQuery = query
    }

    mutating func recordAuthorizedMedia(_ media: [SourceCheckAuthorizedMediaSummary]) {
        authorizedMedia = media
        let mediaIDs = Set(media.map(\.id))
        authorizedMediaFacts = authorizedMediaFacts.filter { mediaIDs.contains($0.key) }
        if !media.contains(where: { $0.id == selectedAuthorizedMediaID }) {
            selectedAuthorizedMediaID = nil
            selectedMetadata = nil
            selectedMetadataError = nil
            selectedFLACStreamInfo = nil
            selectedFLACStreamError = nil
            selectedSpectrumMeasurement = nil
            selectedSpectrumColumns = nil
            selectedSpectrumError = nil
            isAnalyzingSelectedMedia = false
            spectrumRequest = nil
        }
    }

    mutating func replaceAuthorizedMedia(_ media: SourceCheckAuthorizedMediaSummary) {
        if let index = authorizedMedia.firstIndex(where: { $0.id == media.id }) {
            authorizedMedia[index] = media
        } else {
            authorizedMedia.append(media)
        }
        authorizedMediaFacts.removeValue(forKey: media.id)
        if selectedAuthorizedMediaID == media.id {
            selectedMetadata = nil
            selectedMetadataError = nil
            selectedFLACStreamInfo = nil
            selectedFLACStreamError = nil
            selectedSpectrumMeasurement = nil
            selectedSpectrumColumns = nil
            selectedSpectrumError = nil
            isAnalyzingSelectedMedia = false
            spectrumRequest = nil
        }
    }

    @MainActor
    mutating func scanAuthorizedMedia(using service: SourceCheckMediaFolderAuthorizationService) {
        var scannedFacts: [String: SourceCheckAuthorizedMediaFacts] = [:]
        for media in authorizedMedia {
            var facts = SourceCheckAuthorizedMediaFacts()
            do {
                let displayFacts = try service.displayFacts(for: media.id)
                facts.displayFolderName = displayFacts.parentFolderName
                facts.fileExtension = displayFacts.fileExtension
            } catch {
                // Display-only location metadata is optional; never expose a path on failure.
            }
            do { facts.commonMetadata = try service.commonAudioMetadata(for: media.id) } catch { }
            do {
                facts.fileMetadata = try service.metadata(for: media.id)
            } catch let error as SourceCheckMetadataError {
                facts.status = error.message
            } catch {
                facts.status = SourceCheckMetadataError.unavailable.message
            }
            do {
                facts.flacStreamInfo = try service.flacStreamInfo(for: media.id)
                facts.status = "Metadatos leídos · FLAC"
            } catch let error as SourceCheckMetadataError {
                if facts.status == nil { facts.status = error.message }
            } catch {
                if facts.status == nil { facts.status = SourceCheckMetadataError.unavailable.message }
            }
            scannedFacts[media.id] = facts
        }
        authorizedMediaFacts = scannedFacts
    }

    mutating func selectAuthorizedMedia(id: String) {
        guard authorizedMedia.contains(where: { $0.id == id }) else { return }
        selectedAuthorizedMediaID = id
        selectedSyntheticTrackID = nil
        selectedMetadata = nil
        selectedMetadataError = nil
        selectedFLACStreamInfo = nil
        selectedFLACStreamError = nil
        selectedSpectrumMeasurement = nil
        selectedSpectrumColumns = nil
        selectedSpectrumError = nil
        isAnalyzingSelectedMedia = false
        spectrumRequest = nil
    }

    mutating func beginSpectrumRequest(for id: String) -> UUID? {
        guard selectedAuthorizedMediaID == id, selectedAuthorizedMedia != nil else { return nil }
        let request = UUID()
        spectrumRequest = request
        beginSpectrumAnalysis(for: id)
        return request
    }

    @discardableResult
    mutating func finishSpectrumRequest(_ result: Result<[[Float]], SourceCheckMetadataError>, for id: String, request: UUID) -> Bool {
        guard spectrumRequest == request, selectedAuthorizedMediaID == id else { return false }
        spectrumRequest = nil
        recordSpectrum(result, for: id)
        return true
    }

    @discardableResult
    mutating func finishMeasuredSpectrumRequest(_ result: Result<SourceCheckSpectrumMeasurement, SourceCheckMetadataError>, for id: String, request: UUID) -> Bool {
        guard spectrumRequest == request, selectedAuthorizedMediaID == id else { return false }
        switch result {
        case .success(let measurement):
            guard finishSpectrumRequest(.success(measurement.displayColumns), for: id, request: request) else { return false }
            selectedSpectrumMeasurement = measurement
        case .failure(let error):
            return finishSpectrumRequest(.failure(error), for: id, request: request)
        }
        return true
    }

    mutating func cancelSpectrumRequest(for id: String, request: UUID) {
        guard spectrumRequest == request, selectedAuthorizedMediaID == id else { return }
        spectrumRequest = nil
        cancelSpectrumAnalysis(for: id)
    }

    mutating func beginSpectrumAnalysis(for id: String) {
        guard selectedAuthorizedMediaID == id, selectedAuthorizedMedia != nil else { return }
        selectedSpectrumMeasurement = nil
        selectedSpectrumColumns = nil
        selectedSpectrumError = nil
        isAnalyzingSelectedMedia = true
    }

    mutating func cancelSpectrumAnalysis(for id: String) {
        guard selectedAuthorizedMediaID == id else { return }
        selectedSpectrumMeasurement = nil
        selectedSpectrumColumns = nil
        selectedSpectrumError = nil
        isAnalyzingSelectedMedia = false
    }

    mutating func recordSpectrum(_ result: Result<[[Float]], SourceCheckMetadataError>, for id: String) {
        guard selectedAuthorizedMediaID == id, selectedAuthorizedMedia != nil else { return }
        isAnalyzingSelectedMedia = false
        selectedSpectrumMeasurement = nil
        switch result {
        case .success(let columns): selectedSpectrumColumns = columns; selectedSpectrumError = nil
        case .failure(let error): selectedSpectrumColumns = nil; selectedSpectrumError = error
        }
    }

    mutating func recordFLACStreamInfo(_ result: Result<SourceCheckFLACStreamInfo, SourceCheckMetadataError>, for id: String) {
        guard selectedAuthorizedMediaID == id, selectedAuthorizedMedia != nil else { return }
        switch result {
        case .success(let info): selectedFLACStreamInfo = info; selectedFLACStreamError = nil
        case .failure(let error): selectedFLACStreamInfo = nil; selectedFLACStreamError = error
        }
    }

    mutating func recordMetadata(_ result: Result<SourceCheckFileMetadata, SourceCheckMetadataError>, for id: String) {
        guard selectedAuthorizedMediaID == id, selectedAuthorizedMedia != nil else { return }
        switch result {
        case .success(let metadata): selectedMetadata = metadata; selectedMetadataError = nil
        case .failure(let error): selectedMetadata = nil; selectedMetadataError = error
        }
    }

    func visibleAuthorizedMedia(qualityFilter: SourceCheckQualityFilter = .all) -> [SourceCheckAuthorizedMediaSummary] {
        guard qualityFilter.includesUnanalysed else { return [] }
        guard !searchQuery.isEmpty else { return authorizedMedia }
        return authorizedMedia.filter { $0.name.localizedCaseInsensitiveContains(searchQuery) }
    }

    func libraryHeaderCounts(qualityFilter: SourceCheckQualityFilter) -> String {
        "\(visibleAuthorizedMedia(qualityFilter: qualityFilter).count) autorizadas · \(visibleSyntheticTracks(qualityFilter: qualityFilter).count) demo"
    }

    func makeSnapshot() throws -> SourceCheckStateSnapshot {
        let snapshot = SourceCheckStateSnapshot(
            contractVersion: SourceCheckStateSnapshot.currentVersion,
            mode: mode,
            selectedSyntheticFolder: selectedSyntheticFolder,
            searchQuery: searchQuery,
            authorizedMedia: authorizedMedia
        )
        guard SourceCheckStateSnapshot.isValid(snapshot) else {
            throw SourceCheckStateSnapshotError.invalidSnapshot
        }
        let encoded = try JSONEncoder().encode(snapshot)
        guard encoded.count <= SourceCheckStateSnapshot.maximumEncodedByteCount else {
            throw SourceCheckStateSnapshotError.snapshotTooLarge
        }
        return snapshot
    }
}

struct SourceCheckAuthorizedMediaFacts: Equatable {
    var fileMetadata: SourceCheckFileMetadata?
    var flacStreamInfo: SourceCheckFLACStreamInfo?
    var status: String?
    var displayFolderName: String?
    var fileExtension: String?
    var title: String?
    var commonMetadata: SourceCheckCommonAudioMetadata?
}

struct SourceCheckAuthorizedMediaDisplayFacts: Equatable {
    let parentFolderName: String
    let fileExtension: String?
}

/// App-lifecycle-owned observable reference shared by the UI and status boundary.
final class SourceCheckStateOwner: ObservableObject {
    @Published private(set) var stateStore = SourceCheckStateStore()
    @Published private(set) var authorizationMessage: String?
    @Published private(set) var pendingDuplicateFile: SourceCheckAuthorizedMediaSummary?
    private var duplicateFileService: SourceCheckMediaFolderAuthorizationService?
    private var analysisTask: Task<Void, Never>?
    private var activeRequest: (id: String, token: UUID)?

    @MainActor
    func selectAuthorizedMedia(_ media: SourceCheckAuthorizedMediaSummary) {
        selectAuthorizedMedia(media, using: SourceCheckMediaFolderAuthorizationService())
    }

    @MainActor
    func selectAuthorizedMedia(_ media: SourceCheckAuthorizedMediaSummary, using service: SourceCheckMediaFolderAuthorizationService,
                               analyze: ((String) async throws -> [[Float]])? = nil) {
        guard stateStore.authorizedMedia.contains(where: { $0.id == media.id }) else { return }
        analysisTask?.cancel()
        activeRequest = nil
        var state = stateStore
        SourceCheckIndividualSelection.select(media, using: service, state: &state)
        guard state.selectedAuthorizedMediaID == media.id else { return }
        guard state.selectedFLACStreamInfo != nil else {
            state.recordSpectrum(.failure(.invalidFile), for: media.id)
            stateStore = state
            authorizationMessage = "El espectrograma real está disponible solo para archivos FLAC válidos."
            return
        }
        guard let request = state.beginSpectrumRequest(for: media.id) else { return }
        activeRequest = (media.id, request)
        stateStore = state
        authorizationMessage = "Archivo autorizado; iniciando análisis FLAC."
        analysisTask = Task { @MainActor in
            do {
                if let analyze {
                    let columns = try await analyze(media.id)
                    try Task.checkCancellation()
                    self.finishAnalysis(.success(columns), id: media.id, request: request)
                } else {
                    let measurement = try await service.analyzeFLACWithFormat(for: media.id)
                    try Task.checkCancellation()
                    var updated = self.stateStore
                    guard updated.finishMeasuredSpectrumRequest(.success(measurement), for: media.id, request: request) else { return }
                    self.stateStore = updated
                    self.activeRequest = nil
                    self.authorizationMessage = "Espectrograma calculado desde el FLAC seleccionado."
                }
            } catch is CancellationError {
                var updated = self.stateStore
                updated.cancelSpectrumRequest(for: media.id, request: request)
                self.stateStore = updated
            } catch let error as SourceCheckMetadataError {
                self.finishAnalysis(.failure(error), id: media.id, request: request)
            } catch {
                self.finishAnalysis(.failure(.unavailable), id: media.id, request: request)
            }
        }
    }

    @MainActor
    private func finishAnalysis(_ result: Result<[[Float]], SourceCheckMetadataError>, id: String, request: UUID) {
        var state = stateStore
        guard state.finishSpectrumRequest(result, for: id, request: request) else { return }
        stateStore = state
        activeRequest = nil
        switch result {
        case .success: authorizationMessage = "Espectrograma calculado desde el FLAC seleccionado."
        case .failure(let error): authorizationMessage = "No se pudo calcular el espectrograma: \(error.message)"
        }
    }

    @MainActor
    func cancelAnalysis() {
        analysisTask?.cancel()
        if let request = activeRequest {
            var state = stateStore
            state.cancelSpectrumRequest(for: request.id, request: request.token)
            stateStore = state
        }
        activeRequest = nil
        authorizationMessage = "Análisis cancelado."
    }

    @MainActor
    func authorizeIndividualFile() {
        authorizeIndividualFile(using: SourceCheckMediaFolderAuthorizationService())
    }

    @MainActor
    func authorizeIndividualFile(
        using service: SourceCheckMediaFolderAuthorizationService,
        replacingExisting: SourceCheckAuthorizedMediaSummary? = nil
    ) {
        do {
            if replacingExisting != nil {
                analysisTask?.cancel()
                analysisTask = nil
                activeRequest = nil
            }
            var state = stateStore
            try SourceCheckIndividualSelection.authorize(using: service, state: &state, replacingExisting: replacingExisting)
            state.scanAuthorizedMedia(using: service)
            stateStore = state
            if let media = state.selectedAuthorizedMedia { selectAuthorizedMedia(media, using: service) }
        } catch SourceCheckMediaAuthorizationError.duplicateFile(let existing) {
            pendingDuplicateFile = existing
            duplicateFileService = service
            authorizationMessage = nil
        } catch let error as SourceCheckMediaAuthorizationError {
            authorizationMessage = SourceCheckIndividualSelection.message(for: error)
        } catch { authorizationMessage = "La autorización no está disponible." }
    }

    @MainActor
    func cancelDuplicateFileConfirmation() {
        pendingDuplicateFile = nil
        duplicateFileService = nil
    }

    @MainActor
    func confirmDuplicateFileReplacement() {
        guard let existing = pendingDuplicateFile, let service = duplicateFileService else { return }
        cancelDuplicateFileConfirmation()
        authorizeIndividualFile(using: service, replacingExisting: existing)
    }

    func selectMode(_ mode: SourceCheckMode) {
        update { $0.selectMode(mode) }
    }

    func selectSyntheticFolder(_ folder: SourceCheckFolder) {
        update { $0.selectSyntheticFolder(folder) }
    }

    func setSearchQuery(_ query: String) {
        update { $0.setSearchQuery(query) }
    }

    func recordAuthorizedMedia(_ media: [SourceCheckAuthorizedMediaSummary]) {
        var state = stateStore
        state.recordAuthorizedMedia(media)
        replaceStateStore(state)
    }

    @MainActor
    func scanAuthorizedMedia(using service: SourceCheckMediaFolderAuthorizationService) {
        var state = stateStore
        state.scanAuthorizedMedia(using: service)
        replaceStateStore(state)
    }

    func replaceStateStore(_ state: SourceCheckStateStore) {
        if state.selectedAuthorizedMediaID != stateStore.selectedAuthorizedMediaID {
            authorizationMessage = nil
        }
        if let request = activeRequest,
           state.selectedAuthorizedMediaID != request.id || !state.isAnalyzingSelectedMedia {
            analysisTask?.cancel()
            activeRequest = nil
            authorizationMessage = nil
        }
        stateStore = state
    }

    private func update(_ mutation: (inout SourceCheckStateStore) -> Void) {
        var updatedState = stateStore
        mutation(&updatedState)
        stateStore = updatedState
    }
}

/// Decorates an already-produced Agent Control v1 status response.
/// This adapter does not own or expose an app.get_status route.
enum SourceCheckStatusResponseAdapter {
    enum Error: Swift.Error, Equatable {
        case incompatibleStatusResponse
        case snapshotTooLarge
    }

    static let maximumEncodedResponseByteCount = SourceCheckStateSnapshot.maximumEncodedByteCount

    static func addingSourceCheckSnapshot(
        to response: Data,
        state: SourceCheckStateStore
    ) throws -> Data {
        guard let object = try? JSONSerialization.jsonObject(with: response),
              var responseFields = object as? [String: Any],
              let version = responseFields["version"] as? NSNumber,
              CFGetTypeID(version) != CFBooleanGetTypeID(),
              version.intValue == 1,
              let status = responseFields["status"] as? String,
              status == "completed",
              var snapshot = responseFields["snapshot"] as? [String: Any] else {
            throw Error.incompatibleStatusResponse
        }

        let sourceCheckSnapshot: SourceCheckStateSnapshot
        do {
            sourceCheckSnapshot = try state.makeSnapshot()
        } catch SourceCheckStateSnapshotError.snapshotTooLarge {
            throw Error.snapshotTooLarge
        } catch {
            throw Error.incompatibleStatusResponse
        }

        let encodedSourceCheckSnapshot: Data
        do {
            encodedSourceCheckSnapshot = try JSONEncoder().encode(sourceCheckSnapshot)
        } catch {
            throw Error.incompatibleStatusResponse
        }

        guard let sourceCheckObject = try? JSONSerialization.jsonObject(with: encodedSourceCheckSnapshot),
              let sourceCheckFields = sourceCheckObject as? [String: Any] else {
            throw Error.incompatibleStatusResponse
        }
        snapshot["sourceCheck"] = sourceCheckFields
        responseFields["snapshot"] = snapshot

        guard let decoratedResponse = try? JSONSerialization.data(withJSONObject: responseFields, options: [.sortedKeys]),
              decoratedResponse.count <= maximumEncodedResponseByteCount else {
            throw Error.snapshotTooLarge
        }
        return decoratedResponse
    }
}

protocol SourceCheckAgentControlTransport {
    func send(request: Data, timeoutSeconds: Int) throws -> Data
}

@MainActor
protocol SourceCheckFolderAuthorizing {
    func authorizeFolder() throws -> [SourceCheckAuthorizedMediaSummary]
}

@MainActor
struct SourceCheckAgentControlClient: SourceCheckFolderAuthorizing {
    private let transport: SourceCheckAgentControlTransport

    init(transport: SourceCheckAgentControlTransport) {
        self.transport = transport
    }

    func authorizeFolder() throws -> [SourceCheckAuthorizedMediaSummary] {
        let response = try transport.send(
            request: SourceCheckAgentControlFolderAuthorization.makeRequest(),
            timeoutSeconds: SourceCheckAgentControlFolderAuthorization.timeoutSeconds
        )
        return try SourceCheckAgentControlFolderAuthorization.decodeResponse(response)
    }
}

enum SourceCheckAgentControlFolderAuthorization {
    enum Error: Swift.Error, Equatable {
        case invalidResponse
        case unsupportedVersion
        case remoteStatus(String)
    }

    static let protocolVersion = 1
    static let timeoutSeconds = 120

    // Keep this payload aligned with Agent Control v1; the current API does not expose folder identity.
    static func makeRequest() -> Data {
        Data(#"{"command":"media.authorize_folder","version":1}"#.utf8)
    }

    static func decodeResponse(_ response: Data) throws -> [SourceCheckAuthorizedMediaSummary] {
        guard let object = try? JSONSerialization.jsonObject(with: response),
              let payload = object as? [String: Any],
              let version = payload["version"] as? NSNumber,
              CFGetTypeID(version) != CFBooleanGetTypeID(),
              version.doubleValue.isFinite,
              version.doubleValue.rounded(.towardZero) == version.doubleValue else {
            throw Error.invalidResponse
        }
        guard version.intValue == protocolVersion else { throw Error.unsupportedVersion }
        guard let status = payload["status"] as? String else { throw Error.invalidResponse }
        guard status == "completed" else { throw Error.remoteStatus(status) }
        guard let values = payload["media"] as? [[String: Any]] else { throw Error.invalidResponse }

        var seenIDs = Set<String>()
        return try values.map { value in
            guard let id = value["id"] as? String,
                  !id.isEmpty,
                  id.utf8.count <= 64,
                  let name = value["name"] as? String,
                  !name.isEmpty,
                  seenIDs.insert(id).inserted else {
                throw Error.invalidResponse
            }
            return SourceCheckAuthorizedMediaSummary(id: id, name: name)
        }
    }
}

enum SourceCheckMode: String, CaseIterable, Codable, Identifiable {
    case spek
    case fakinTheFunk

    var id: Self { self }

    var label: String {
        switch self {
        case .spek: "Spek"
        case .fakinTheFunk: "Fakin' The Funk"
        }
    }
}

enum AnalysisWorkbenchDestination: String, CaseIterable, Identifiable {
    case analysis
    case sourceCheck

    var id: Self { self }

    var label: String {
        switch self {
        case .analysis: "Análisis"
        case .sourceCheck: "Source Check"
        }
    }
}

struct AnalysisWorkbenchNavigationState {
    private(set) var destination: AnalysisWorkbenchDestination = .analysis

    mutating func openSourceCheck() {
        destination = .sourceCheck
    }

    mutating func openAnalysis() {
        destination = .analysis
    }
}

struct SourceCheckModeSelection {
    private(set) var selectedMode: SourceCheckMode = .spek

    mutating func select(_ mode: SourceCheckMode) {
        selectedMode = mode
    }
}

struct SourceCheckVisualPresentation {
    let selectedMediaName: String?
    var syntheticTrackName: String? = nil
    var spectrumColumns: [[Float]]? = nil
    var analyzing = false
    var analysisError: SourceCheckMetadataError? = nil
    var sampleRateHz: Double? = nil
    var durationSeconds: Double? = nil
    var onCancel: (() -> Void)? = nil
    var showsSyntheticSpectrum: Bool { selectedMediaName == nil }
    var sourceTitle: String { selectedMediaName ?? "Archivo de prueba sintético" }
    var provenanceLabel: String { "INDETERMINADA" }
}

enum SourceCheckLayout {
    static let librarySidebarWidth: CGFloat = 216
    static let spectrumMinimumHeight: CGFloat = 90
}

struct SourceCheckView: View {
    @ObservedObject var stateOwner: SourceCheckStateOwner

    init(stateOwner: SourceCheckStateOwner) {
        self.stateOwner = stateOwner
    }

    private var stateStore: SourceCheckStateStore { stateOwner.stateStore }

    private var stateStoreBinding: Binding<SourceCheckStateStore> {
        Binding(
            get: { stateOwner.stateStore },
            set: { stateOwner.replaceStateStore($0) }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            if stateStore.mode == .spek {
                Text(stateStore.compactSourceFacts)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10).padding(.vertical, 4)
            }

            Group {
                switch stateStore.mode {
                case .spek:
                    VStack(spacing: 0) {
                        HStack {
                            Button("Elegir archivo de audio") { stateOwner.authorizeIndividualFile() }
                                .accessibilityLabel("Elegir y autorizar un archivo de audio, incluido FLAC")
                            if let authorizationMessage = stateOwner.authorizationMessage {
                                Text(authorizationMessage).font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }.padding(.horizontal, 10).padding(.top, 8)
                        SourceCheckSpekView(presentation: SourceCheckVisualPresentation(
                        selectedMediaName: stateStore.selectedAuthorizedMedia?.name,
                        syntheticTrackName: stateStore.selectedSyntheticTrack?.id,
                        spectrumColumns: stateStore.selectedSpectrumColumns,
                        analyzing: stateStore.isAnalyzingSelectedMedia,
                        analysisError: stateStore.selectedSpectrumError,
                        sampleRateHz: stateStore.selectedSpectrumMeasurement?.sampleRate,
                        durationSeconds: stateStore.selectedFLACStreamInfo.map { Double($0.totalSamples) / Double($0.sampleRate) },
                        onCancel: { stateOwner.cancelAnalysis() }
                        ))
                    }
                case .fakinTheFunk:
                    SourceCheckFakinView(stateOwner: stateOwner)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(red: 0.055, green: 0.071, blue: 0.09))
        .foregroundStyle(Color.white.opacity(0.92))
        .alert("Archivo duplicado", isPresented: Binding(
            get: { stateOwner.pendingDuplicateFile != nil },
            set: { if !$0 { stateOwner.cancelDuplicateFileConfirmation() } }
        )) {
            Button("Cancelar", role: .cancel) { stateOwner.cancelDuplicateFileConfirmation() }
            Button("Continuar", role: .destructive) { stateOwner.confirmDuplicateFileReplacement() }
        } message: {
            Text("Este archivo ya existe. Si eliges continuar, se reemplazará la entrada existente y se perderán los cambios y el análisis.")
        }
        .onDisappear { stateOwner.cancelAnalysis() }
    }
}

@MainActor
enum SourceCheckIndividualSelection {
    static func authorize(
        using service: SourceCheckMediaFolderAuthorizationService,
        state: inout SourceCheckStateStore,
        replacingExisting: SourceCheckAuthorizedMediaSummary? = nil
    ) throws {
        let media: SourceCheckAuthorizedMediaSummary
        if let replacingExisting {
            media = try service.confirmReplacement(of: replacingExisting)
            state.replaceAuthorizedMedia(media)
        } else {
            media = try service.authorizeFile()
            state.recordAuthorizedMedia(state.authorizedMedia + [media])
        }
        select(media, using: service, state: &state)
    }

    static func select(_ media: SourceCheckAuthorizedMediaSummary, using service: SourceCheckMediaFolderAuthorizationService, state: inout SourceCheckStateStore) {
        state.selectAuthorizedMedia(id: media.id)
        do { state.recordMetadata(.success(try service.metadata(for: media.id)), for: media.id) }
        catch let error as SourceCheckMetadataError { state.recordMetadata(.failure(error), for: media.id) }
        catch { state.recordMetadata(.failure(.unavailable), for: media.id) }
        do { state.recordFLACStreamInfo(.success(try service.flacStreamInfo(for: media.id)), for: media.id) }
        catch let error as SourceCheckMetadataError { state.recordFLACStreamInfo(.failure(error), for: media.id) }
        catch { state.recordFLACStreamInfo(.failure(.unavailable), for: media.id) }
    }

    static func message(for error: SourceCheckMediaAuthorizationError) -> String {
        switch error {
        case .cancelled: "Autorización cancelada."
        case .invalidFile, .invalidFolder: "Selecciona un archivo de audio compatible."
        case .duplicateFile: "El archivo ya está en la biblioteca."
        case .unauthorized: "No se pudo obtener acceso al archivo."
        case .unavailable: "La autorización no está disponible."
        case .systemFailure(let domain, let code): "La autorización no está disponible (\(domain): \(code))."
        }
    }
}

enum SourceCheckSpekDemo {
    static let frequencyLabels = ["24 kHz", "20 kHz", "10 kHz", "1 kHz", "0 Hz"]
    static let intensityLabels = ["0 dB", "−20 dB", "−40 dB", "−60 dB", "−80 dB", "−100 dB", "−120 dB"]
    static let timeLabels = ["00:00", "00:30", "01:00", "01:30", "02:00", "02:30", "03:00", "03:30"]
    static let columns = 256
    static let rows = 64

    static func energy(column: Int, row: Int) -> Double {
        func band(_ center: Double, _ width: Double) -> Double {
            exp(-pow((Double(row) - center) / width, 2))
        }
        let x = Double(column)
        let grain = Double((column * 17 + row * 31 + column * row * 7) % 23) / 23
        let transient = column % 19 < 2 && grain > 0.28 ? 0.42 : 0.0
        return min(1, band(8 + sin(x * 0.16) * 1.4, 1.05) * 0.68
            + band(27 + sin(x * 0.045) * 3.2, 1.8) * 0.46
            + band(48 + sin(x * 0.075) * 4, 2.2) * 0.31 + transient + grain * 0.11)
    }
}

private struct SourceCheckSpekView: View {
    let presentation: SourceCheckVisualPresentation

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Análisis de frecuencias").font(.system(size: 15, weight: .semibold))
                        Spacer()
                        Text(presentation.showsSyntheticSpectrum ? "DATOS ILUSTRATIVOS" : presentation.spectrumColumns == nil ? (presentation.analyzing ? "ANALIZANDO" : presentation.analysisError == nil ? "SIN ANALIZAR" : "ERROR") : "FLAC ANALIZADO")
                            .font(.system(size: 10, weight: .bold)).foregroundStyle(.cyan)
                    }
                    if presentation.showsSyntheticSpectrum {
                        SourceCheckSpekDemoView().frame(minHeight: SourceCheckLayout.spectrumMinimumHeight, maxHeight: .infinity)
                    } else if let columns = presentation.spectrumColumns {
                        SourceCheckRealSpectrumView(
                            columns: columns,
                            sampleRateHz: presentation.sampleRateHz,
                            durationSeconds: presentation.durationSeconds
                        )
                            .frame(minHeight: SourceCheckLayout.spectrumMinimumHeight, maxHeight: .infinity)
                    } else if presentation.analyzing {
                        VStack(spacing: 8) {
                            ProgressView("Analizando FLAC…")
                            Button("Cancelar análisis") { presentation.onCancel?() }
                        }.frame(maxWidth: .infinity, minHeight: SourceCheckLayout.spectrumMinimumHeight, maxHeight: .infinity)
                    } else if let error = presentation.analysisError {
                        Label("No se pudo analizar el FLAC: \(error.message)", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity, minHeight: SourceCheckLayout.spectrumMinimumHeight, maxHeight: .infinity)
                    } else {
                        Text("No hay espectrograma: el archivo no se ha analizado.")
                            .font(.system(size: 12)).foregroundStyle(.white.opacity(0.7))
                            .frame(maxWidth: .infinity, minHeight: SourceCheckLayout.spectrumMinimumHeight, maxHeight: .infinity)
                    }
                }.padding(7).frame(maxHeight: .infinity).background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 8))

        }.padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }


}

enum SourceCheckSpectrumPalette {
    struct RGB: Equatable {
        let red: Double
        let green: Double
        let blue: Double
    }

    // Empirical samples from the installed Spek 0.8.5 legend at 10 dB intervals.
    // Linear interpolation keeps the mapping continuous between measured levels.
    private static let referenceRGB: [(Double, Double, Double)] = [
        (7, 0, 8), (51, 0, 127), (40, 0, 252), (1, 28, 255),
        (1, 131, 255), (2, 254, 255), (12, 255, 5), (80, 253, 1),
        (161, 254, 1), (247, 254, 2), (255, 163, 2), (254, 76, 0), (253, 0, 6)
    ]

    static func displayLevel(decibels: Double) -> Double {
        let decibels = decibels.isFinite ? decibels : -120
        return (max(-120, min(0, decibels)) + 120) / 120
    }

    static func color(decibels: Double) -> RGB {
        let position = displayLevel(decibels: decibels) * Double(referenceRGB.count - 1)
        let lower = min(Int(position), referenceRGB.count - 1)
        let upper = min(lower + 1, referenceRGB.count - 1)
        let fraction = position - Double(lower)
        let a = referenceRGB[lower], b = referenceRGB[upper]
        // Display-only brightness; measured dB levels and palette positions are unchanged.
        func interpolate(_ x: Double, _ y: Double) -> Double {
            min(1, (x + (y - x) * fraction) / 255 * 1.06)
        }
        return RGB(red: interpolate(a.0, b.0), green: interpolate(a.1, b.1), blue: interpolate(a.2, b.2))
    }

    static func color(magnitude: Float) -> RGB {
        guard magnitude.isFinite, magnitude > 0 else { return color(decibels: -120) }
        return color(decibels: 20 * log10(Double(magnitude)))
    }

    struct Sample: Equatable {
        let rgb: RGB
        let opacity: Double
    }

    static let background = Color.black

    static func sample(decibels: Double) -> Sample {
        Sample(rgb: color(decibels: decibels),
               opacity: 1)
    }

    static func legendDecibels(position: Double) -> Double {
        -120 + max(0, min(1, position)) * 120
    }

    static func legendSample(position: Double) -> Sample {
        sample(decibels: legendDecibels(position: position))
    }

    static func swiftUIColor(_ sample: Sample) -> Color {
        Color(red: sample.rgb.red, green: sample.rgb.green, blue: sample.rgb.blue)
            .opacity(sample.opacity)
    }

}

enum SourceCheckSpectrumDisplay {
    static func decibelColumns(_ columns: [[Float]], maxColumns: Int) -> [[Double]] {
        guard !columns.isEmpty, maxColumns > 0, let bins = columns.first?.count, bins > 0,
              columns.allSatisfy({ $0.count == bins }) else { return [] }
        let count = min(columns.count, maxColumns)
        return (0..<count).map { index in
            let start = index * columns.count / count
            let end = (index + 1) * columns.count / count
            var sums = [Double](repeating: 0, count: bins)
            for column in columns[start..<end] {
                for bin in 0..<bins {
                    let magnitude = column[bin]
                    let db = magnitude.isFinite && magnitude > 0 ? 20 * log10(Double(magnitude)) : -120
                    sums[bin] += max(-120, db)
                }
            }
            return sums.map { $0 / Double(end - start) }
        }
    }
}

private struct SourceCheckRealSpectrumView: View {
    @Environment(\.displayScale) private var displayScale
    let columns: [[Float]]
    let sampleRateHz: Double?
    let durationSeconds: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Espectro FLAC · \(columns.count) ventanas · \(durationLabel) · color: nivel FFT medido")
                .font(.system(size: 10, design: .monospaced)).foregroundStyle(.white.opacity(0.7))
            HStack(spacing: 5) {
                frequencyScale
                    .font(.system(size: 9, design: .monospaced)).foregroundStyle(.white.opacity(0.7))
                Canvas { context, size in
                    let pixelColumns = max(1, Int((size.width * displayScale).rounded(.down)))
                    let displayed = SourceCheckSpectrumDisplay.decibelColumns(columns, maxColumns: pixelColumns)
                    guard let bins = displayed.first?.count, bins > 0 else { return }
                    let cellWidth = size.width / CGFloat(displayed.count)
                    let cellHeight = size.height / CGFloat(bins)
                    for (x, column) in displayed.enumerated() {
                        for (bin, decibels) in column.enumerated() {
                            let color = SourceCheckSpectrumPalette.swiftUIColor(
                                SourceCheckSpectrumPalette.sample(decibels: decibels))
                            let y = CGFloat(bins - 1 - bin) * cellHeight
                            context.fill(Path(CGRect(x: CGFloat(x) * cellWidth, y: y,
                                width: cellWidth, height: cellHeight + 0.25)),
                                with: .color(color))
                        }
                    }
                }
                .background(SourceCheckSpectrumPalette.background)
                .accessibilityLabel("Espectrograma real calculado con muestras decodificadas del archivo FLAC seleccionado")
                decibelScale
            }
            timeScale
        }
        .padding(4)
    }

    private var maxFrequencyLabel: String {
        guard let sampleRateHz, sampleRateHz.isFinite, sampleRateHz > 0 else { return "máx." }
        let nyquist = sampleRateHz / 2
        return nyquist >= 1000 ? String(format: "%.2f kHz", nyquist / 1000) : String(format: "%.0f Hz", nyquist)
    }

    private var timeScale: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                ForEach(timeLabels.indices, id: \.self) { _ in
                    Rectangle()
                        .fill(Color.white.opacity(0.5))
                        .frame(width: 1, height: 5)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 5)
            .background(Color.white.opacity(0.14))
            HStack(spacing: 0) {
                ForEach(timeLabels, id: \.self) { label in
                    Text(label)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .font(.system(size: 9, design: .monospaced))
        .foregroundStyle(.white.opacity(0.7))
        .accessibilityLabel("Barra de tiempo de 00:00 a (durationLabel)")
    }

    private var timeLabels: [String] {
        guard let durationSeconds, durationSeconds.isFinite, durationSeconds > 0 else {
            return ["00:00"]
        }
        let duration = Int(durationSeconds.rounded(.down))
        var labels = stride(from: 0, through: (duration / 20) * 20, by: 20)
            .map(formatTime)
        if labels.last != durationLabel {
            labels.append(durationLabel)
        }
        return labels
    }

    private func formatTime(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private var frequencyScale: some View {
        VStack(alignment: .trailing, spacing: 0) {
            ForEach(Array(frequencyLabels.enumerated()), id: \.offset) { index, label in
                Text(label)
                if index < frequencyLabels.count - 1 { Spacer(minLength: 0) }
            }
        }
        .padding(.bottom, 15)
        .frame(width: 54)
        .accessibilityLabel("Frecuencia de \(frequencyLabels.first ?? "máx.") a 0 Hz, escala lineal")
    }

    private var frequencyLabels: [String] {
        guard let sampleRateHz, sampleRateHz.isFinite, sampleRateHz > 0 else {
            return ["máx.", "0 Hz"]
        }
        let nyquist = sampleRateHz / 2
        let wholeKilohertz = stride(from: floor(nyquist / 1000), through: 0, by: -1)
            .map { $0 * 1000 }
        let frequencies = wholeKilohertz.contains(where: { abs($0 - nyquist) < 0.5 })
            ? wholeKilohertz
            : [nyquist] + wholeKilohertz
        return frequencies.map(formatFrequency)
    }

    private var decibelScale: some View {
        HStack(alignment: .top, spacing: 4) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(stride(from: 0, through: -120, by: -5)), id: \.self) { value in
                    Text("\(value) dB")
                    if value > -120 { Spacer(minLength: 0) }
                }
            }
            Canvas { context, size in
                let rows = max(1, Int(ceil(size.height)))
                for row in 0..<rows {
                    let position = 1 - (Double(row) + 0.5) / Double(rows)
                    let sample = SourceCheckSpectrumPalette.legendSample(position: position)
                    let top = size.height * CGFloat(row) / CGFloat(rows)
                    let bottom = size.height * CGFloat(row + 1) / CGFloat(rows)
                    context.fill(Path(CGRect(x: 0, y: top, width: size.width, height: bottom - top)),
                                 with: .color(SourceCheckSpectrumPalette.swiftUIColor(sample)))
                }
            }
                .background(SourceCheckSpectrumPalette.background)
                .frame(width: 9)
                .padding(.bottom, 15)
        }
        .font(.system(size: 8, design: .monospaced))
        .foregroundStyle(.white.opacity(0.7))
        .padding(.bottom, 15)
        .frame(width: 54)
        .accessibilityLabel("Nivel FFT medido de 0 a −120 dB")
    }

    private func formatFrequency(_ frequencyHz: Double) -> String {
        guard frequencyHz >= 1000 else { return String(format: "%.0f Hz", frequencyHz) }
        return String(format: "%.2f kHz", frequencyHz / 1000)
    }

    private var durationLabel: String {
        guard let durationSeconds, durationSeconds.isFinite, durationSeconds > 0 else { return "duración desconocida" }
        let seconds = Int(durationSeconds.rounded())
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }
}

private struct SourceCheckSpekDemoView: View {
    private let palette: [Color] = [
        Color(red: 28/255, green: 16/255, blue: 77/255),
        Color(red: 45/255, green: 44/255, blue: 168/255),
        Color(red: 26/255, green: 115/255, blue: 209/255),
        Color(red: 20/255, green: 201/255, blue: 220/255),
        Color(red: 56/255, green: 213/255, blue: 107/255),
        Color(red: 246/255, green: 237/255, blue: 89/255)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Espectrograma sintético · sin audio · duración ilustrativa 03:30")
                .font(.system(size: 10)).foregroundStyle(.white.opacity(0.7))
            HStack(alignment: .top, spacing: 5) {
                scale(SourceCheckSpekDemo.frequencyLabels, alignment: .trailing)
                    .frame(width: 44)
                    .accessibilityLabel("Frecuencia de 24 kHz a 0 Hz, escala ilustrativa")
                VStack(spacing: 4) {
                    Canvas { context, size in
                        let width = size.width / CGFloat(SourceCheckSpekDemo.columns)
                        let height = size.height / CGFloat(SourceCheckSpekDemo.rows)
                        for column in 0..<SourceCheckSpekDemo.columns {
                            for row in 0..<SourceCheckSpekDemo.rows {
                                let energy = SourceCheckSpekDemo.energy(column: column, row: row)
                                guard energy >= 0.08 else { continue }
                                let index = min(palette.count - 1, Int(energy * Double(palette.count)))
                                let tile = CGRect(x: CGFloat(column) * width, y: CGFloat(row) * height, width: width + 0.2, height: height + 0.2)
                                context.fill(Path(tile), with: .color(palette[index].opacity(0.14 + energy * 0.78)))
                            }
                        }
                    }
                    .background(Color.black)
                    .accessibilityLabel("Espectrograma ilustrativo sintético; no generado a partir de audio")
                    HStack(spacing: 0) {
                        ForEach(SourceCheckSpekDemo.timeLabels, id: \.self) { label in
                            Text(label).frame(maxWidth: .infinity)
                        }
                    }
                    .accessibilityLabel("Tiempo de demostración de 00:00 a 03:30")
                }
                scale(SourceCheckSpekDemo.intensityLabels, alignment: .leading)
                    .frame(width: 49)
                    .accessibilityLabel("Intensidad ilustrativa de 0 a menos 120 decibelios")
                LinearGradient(colors: palette.reversed(), startPoint: .top, endPoint: .bottom)
                    .frame(width: 8)
                    .accessibilityLabel("Leyenda de intensidad ilustrativa, de amarillo a violeta")
            }
            .font(.system(size: 9, design: .monospaced))
            .foregroundStyle(.white.opacity(0.7))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func scale(_ labels: [String], alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                Text(label)
                if index < labels.count - 1 { Spacer(minLength: 0) }
            }
        }
        .padding(.bottom, 15)
    }
}

enum SourceCheckColumn: String, CaseIterable, Identifiable {
    case name, title, artist, album, duration, actualDuration, bitrate, realBitrate, codec, sampleRate, bitDepth
    case channels, channelMode, size, modified, folder, status, notes
    case filenameAndPath, fileExtension, silence, clipping, maximumClipping, genre
    case replayGainTrack, replayGainAlbum, conductor, composer, year, trackNumber, albumArtist, vbr, vendor, bpm

    var id: Self { self }

    var label: String {
        switch self {
        case .name: "Nombre"
        case .title: "Título"
        case .artist: "Artista"
        case .album: "Álbum"
        case .duration: "Duración"
        case .actualDuration: "Duración real"
        case .bitrate: "Bitrate"
        case .realBitrate: "Bitrate real"
        case .codec: "Codec"
        case .sampleRate: "Frecuencia"
        case .bitDepth: "Profundidad"
        case .channels: "Canales"
        case .channelMode: "Modo de canal"
        case .size: "Tamaño"
        case .modified: "Modificado"
        case .folder: "Ruta"
        case .status: "Estado"
        case .notes: "Nota"
        case .filenameAndPath: "Nombre y ruta"
        case .fileExtension: "Extensión"
        case .silence: "Silencio"
        case .clipping: "Recorte"
        case .maximumClipping: "Recorte máx."
        case .genre: "Género"
        case .replayGainTrack: "ReplayGain (canción)"
        case .replayGainAlbum: "ReplayGain (álbum)"
        case .conductor: "Conductor"
        case .composer: "Compositor"
        case .year: "Año"
        case .trackNumber: "N.º pista"
        case .albumArtist: "Artista álbum"
        case .vbr: "VBR"
        case .vendor: "Vendor"
        case .bpm: "BPM"
        }
    }

    var defaultWidth: Double {
        switch self {
        case .name: 210
        case .title: 180
        case .artist: 140
        case .album: 180
        case .duration: 82
        case .actualDuration: 100
        case .bitrate: 88
        case .realBitrate: 100
        case .codec: 96
        case .sampleRate: 104
        case .bitDepth: 90
        case .channels: 80
        case .channelMode: 110
        case .size: 90
        case .modified: 130
        case .folder: 190
        case .status: 118
        case .notes: 180
        case .filenameAndPath: 280
        case .fileExtension: 110
        case .silence: 110
        case .clipping: 110
        case .maximumClipping: 120
        case .genre: 140
        case .replayGainTrack: 150
        case .replayGainAlbum: 150
        case .conductor: 140
        case .composer: 140
        case .year: 90
        case .trackNumber: 100
        case .albumArtist: 160
        case .vbr: 80
        case .vendor: 120
        case .bpm: 80
        }
    }

    var minimumWidth: Double { 64 }
    var maximumWidth: Double { 420 }
}

struct SourceCheckColumnWidths {
    private(set) var values: [SourceCheckColumn: Double]

    init() {
        values = Dictionary(uniqueKeysWithValues: SourceCheckColumn.allCases.map { ($0, $0.defaultWidth) })
    }

    func width(for column: SourceCheckColumn) -> Double {
        values[column] ?? column.defaultWidth
    }

    mutating func setWidth(_ proposedWidth: Double, for column: SourceCheckColumn) {
        guard proposedWidth.isFinite else { return }
        values[column] = min(column.maximumWidth, max(column.minimumWidth, proposedWidth))
    }
}

enum SourceCheckFolder: String, CaseIterable, Codable, Identifiable {
    case allMusic
    case music
    case house
    case techno
    case downloads

    var id: Self { self }

    var label: String {
        switch self {
        case .allMusic: "Toda la música"
        case .music: "Música"
        case .house: "House"
        case .techno: "Techno"
        case .downloads: "Descargas"
        }
    }

    var symbol: String {
        switch self {
        case .allMusic: "music.note.list"
        case .music: "folder.fill"
        case .house, .techno, .downloads: "folder"
        }
    }

    func contains(trackFolder: String) -> Bool {
        switch self {
        case .allMusic:
            true
        case .music:
            trackFolder == "Música" || trackFolder.hasPrefix("Música/")
        case .house:
            trackFolder == "Música/House"
        case .techno:
            trackFolder == "Música/Techno"
        case .downloads:
            trackFolder == "Descargas"
        }
    }
}

struct SourceCheckFolderNavigation {
    private(set) var selectedFolder: SourceCheckFolder = .allMusic

    mutating func select(_ folder: SourceCheckFolder) {
        selectedFolder = folder
    }

    func includes(trackFolder: String) -> Bool {
        selectedFolder.contains(trackFolder: trackFolder)
    }
}

enum DemoQuality: String, CaseIterable {
    case healthy = "Correcto"
    case review = "Revisar"
    case poor = "Deficiente"

    var tint: Color {
        switch self {
        case .healthy: .green
        case .review: .orange
        case .poor: .red
        }
    }
}

enum SourceCheckQualityFilter: String, CaseIterable, Identifiable {
    case all = "Todos"
    case healthy = "Correcto"
    case review = "Revisar"
    case poor = "Deficiente"
    case unanalysed = "Sin analizar"

    static let handOrder: [Self] = [.poor, .review, .healthy, .all, .unanalysed]

    var id: Self { self }
    var includesUnanalysed: Bool { self == .all || self == .unanalysed }
    var handSymbol: String {
        switch self {
        case .poor: "hand.thumbsdown.fill"
        case .review: "hand.point.up.fill"
        case .healthy: "hand.thumbsup.fill"
        case .all: "hand.raised.fill"
        case .unanalysed: "questionmark.circle"
        }
    }
    var handColor: Color {
        switch self {
        case .poor: .red
        case .review: .yellow
        case .healthy: .green
        case .all: .orange
        case .unanalysed: .secondary
        }
    }
    var handDescription: String {
        switch self {
        case .poor: "Muestra las pistas clasificadas como deficientes."
        case .review: "Muestra las pistas clasificadas para revisar."
        case .healthy: "Muestra las pistas clasificadas como correctas."
        case .all: "Muestra todas las pistas, incluidas las que no se han analizado."
        case .unanalysed: "Muestra los archivos sin una clasificación de calidad."
        }
    }
    func isSelected(in selection: Self) -> Bool { self == selection }

    func includes(_ quality: DemoQuality) -> Bool {
        self == .all || rawValue == quality.rawValue
    }
}

struct DemoTrack: Identifiable {
    let id: String
    let artist: String
    let album: String
    let duration: String
    let bitrate: String
    let codec: String
    let sampleRate: String
    let bitDepth: String
    let channels: String
    let size: String
    let modified: String
    let folder: String
    let quality: DemoQuality
    let note: String

    func value(for column: SourceCheckColumn) -> String {
        switch column {
        case .name: id
        case .title: id
        case .artist: artist
        case .album: album
        case .duration: duration
        case .actualDuration: duration
        case .bitrate: bitrate
        case .realBitrate: bitrate
        case .codec: codec
        case .sampleRate: sampleRate
        case .bitDepth: bitDepth
        case .channels: channels
        case .channelMode: channels
        case .size: size
        case .modified: modified
        case .folder: folder
        case .status: quality.rawValue
        case .notes: note
        case .filenameAndPath, .fileExtension, .silence, .clipping, .maximumClipping, .genre,
             .replayGainTrack, .replayGainAlbum, .conductor, .composer, .year, .trackNumber,
             .albumArtist, .vbr, .vendor, .bpm: "—"
        }
    }
}

enum SourceCheckDemoLibrary {
    static let tracks = [
        DemoTrack(id: "After the Signal.wav", artist: "Mira Sol", album: "Night Lines", duration: "04:04", bitrate: "1,411 kb/s", codec: "PCM", sampleRate: "44.1 kHz", bitDepth: "16 bit", channels: "Estéreo", size: "41.2 MB", modified: "2026-10-18", folder: "Música/House", quality: .review, note: "Ejemplo sintético"),
        DemoTrack(id: "Blue Current.flac", artist: "North Arcade", album: "Soft Focus", duration: "03:42", bitrate: "921 kb/s", codec: "FLAC", sampleRate: "48 kHz", bitDepth: "24 bit", channels: "Estéreo", size: "25.7 MB", modified: "2026-10-12", folder: "Música/House", quality: .healthy, note: "Ejemplo sintético"),
        DemoTrack(id: "Glass Harbor.mp3", artist: "Lena Vale", album: "Low Tide", duration: "05:16", bitrate: "320 kb/s", codec: "MP3", sampleRate: "44.1 kHz", bitDepth: "—", channels: "Estéreo", size: "12.1 MB", modified: "2026-09-29", folder: "Música/Techno", quality: .poor, note: "Origen desconocido"),
        DemoTrack(id: "Open Circuit.aiff", artist: "Signal Bloom", album: "Patterns", duration: "06:08", bitrate: "2,304 kb/s", codec: "PCM", sampleRate: "48 kHz", bitDepth: "24 bit", channels: "Estéreo", size: "101.3 MB", modified: "2026-10-03", folder: "Música/Techno", quality: .healthy, note: "Ejemplo sintético"),
        DemoTrack(id: "Paper Moons.m4a", artist: "Cleo North", album: "Paper Moons", duration: "03:58", bitrate: "256 kb/s", codec: "AAC", sampleRate: "44.1 kHz", bitDepth: "—", channels: "Estéreo", size: "7.4 MB", modified: "2026-09-14", folder: "Descargas", quality: .review, note: "Origen desconocido")
    ]

}

struct SourceCheckBandPresentation {
    let measurement: SourceCheckSpectrumMeasurement
    var value: String {
        guard let power = measurement.bandPower else { return "No disponible" }
        guard power > 0 else { return "Silencio" }
        return String(format: "%.1f dBFS", 10 * log10(power))
    }
}

struct SourceCheckFakinView: View {
    @ObservedObject private var stateOwner: SourceCheckStateOwner
    private var stateStore: SourceCheckStateStore {
        get { stateOwner.stateStore }
        nonmutating set { stateOwner.replaceStateStore(newValue) }
    }
    @State private var qualityFilter = SourceCheckQualityFilter.all
    @State private var columnWidths = SourceCheckColumnWidths()
    @State private var resizingColumn: SourceCheckColumn?
    @State private var resizeOriginWidth = 0.0
    @State private var authorizationMessage: String?
    @State private var duplicateFileConfirmation: SourceCheckAuthorizedMediaSummary?
    @FocusState private var focusedRowID: String?
    @FocusState private var focusedQualityFilter: SourceCheckQualityFilter?
    private let folderAuthorizer: any SourceCheckFolderAuthorizing
    private let fileAuthorizer: SourceCheckMediaFolderAuthorizationService

    init(
        stateOwner: SourceCheckStateOwner,
        folderAuthorizer: (any SourceCheckFolderAuthorizing)? = nil,
        fileAuthorizer: SourceCheckMediaFolderAuthorizationService? = nil
    ) {
        self.stateOwner = stateOwner
        self.folderAuthorizer = folderAuthorizer ?? SourceCheckMediaFolderAuthorizationService()
        self.fileAuthorizer = fileAuthorizer ?? SourceCheckMediaFolderAuthorizationService()
    }


    private var visibleTracks: [DemoTrack] {
        stateStore.visibleSyntheticTracks(qualityFilter: qualityFilter)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Text("FAKIN' THE FUNK")
                    .font(.system(size: 11, weight: .bold))
                Text("Biblioteca y análisis de calidad")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Button("Importar archivos") {
                    authorizationMessage = nil
                    do {
                        let media = try fileAuthorizer.authorizeFile()
                        stateOwner.recordAuthorizedMedia(stateOwner.stateStore.authorizedMedia + [media])
                        stateOwner.scanAuthorizedMedia(using: fileAuthorizer)
                        stateOwner.selectAuthorizedMedia(media, using: fileAuthorizer)
                    } catch SourceCheckMediaAuthorizationError.duplicateFile(let existing) {
                        duplicateFileConfirmation = existing
                    } catch let error as SourceCheckMediaAuthorizationError {
                        authorizationMessage = SourceCheckIndividualSelection.message(for: error)
                    } catch {
                        authorizationMessage = "La autorización no está disponible."
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(red: 0.11, green: 0.58, blue: 0.78))
                .accessibilityLabel("Importar archivos de música")
                Button("Seleccionar carpeta") {
                    do {
                        let media = try folderAuthorizer.authorizeFolder()
                        stateStore.recordAuthorizedMedia(media)
                        if let service = folderAuthorizer as? SourceCheckMediaFolderAuthorizationService {
                            stateOwner.scanAuthorizedMedia(using: service)
                        }
                        authorizationMessage = media.isEmpty
                            ? "No se encontraron archivos de audio compatibles."
                            : "Carpeta autorizada: \(media.count) archivo(s)."
                    } catch let error as SourceCheckMediaAuthorizationError {
                        authorizationMessage = switch error {
                        case .cancelled: "Autorización cancelada."
                        case .invalidFolder, .invalidFile: "La selección no es una carpeta válida."
                        case .duplicateFile: "El archivo ya está en la biblioteca."
                        case .unauthorized: "No se pudo obtener acceso a la carpeta."
                        case .unavailable: "La autorización no está disponible."
                        case .systemFailure(let domain, let code): "La autorización no está disponible (\(domain): \(code))."
                        }
                    } catch {
                        authorizationMessage = "La autorización no está disponible."
                    }
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Seleccionar directorio de música")
            }
            .padding(8)
            .background(Color.white.opacity(0.07))
            handFilters
            header
                .padding(10)
            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.cyan)
                    .accessibilityHidden(true)
                Text("Los archivos autorizados muestran datos reales; la biblioteca demo sirve como referencia visual.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.72))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cyan.opacity(0.08), in: RoundedRectangle(cornerRadius: 7))

            bandMeasurement
            HStack(spacing: 0) {
                libraryTable
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.black.opacity(0.16))
        }
        .padding(0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .alert("Archivo duplicado", isPresented: Binding(
            get: { duplicateFileConfirmation != nil },
            set: { if !$0 { duplicateFileConfirmation = nil } }
        )) {
            Button("Cancelar", role: .cancel) { duplicateFileConfirmation = nil }
            Button("Continuar", role: .destructive) {
                let existing = duplicateFileConfirmation
                duplicateFileConfirmation = nil
                if let existing {
                    stateOwner.authorizeIndividualFile(using: fileAuthorizer, replacingExisting: existing)
                }
            }
        } message: {
            Text("Este archivo ya existe. Si eliges continuar, se reemplazará la entrada existente y se perderán los cambios y el análisis.")
        }
    }

    private var handFilters: some View {
        HStack(spacing: 6) {
            Text("Calidad:")
                .font(.system(size: 11, weight: .medium))
            ForEach(SourceCheckQualityFilter.handOrder) { filter in
                Button {
                    qualityFilter = filter
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: filter.handSymbol)
                            .foregroundStyle(filter.handColor)
                            .accessibilityHidden(true)
                        Text(filter.rawValue)
                        if filter.isSelected(in: qualityFilter) {
                            Image(systemName: "checkmark")
                                .accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(.bordered)
                .focused($focusedQualityFilter, equals: filter)
                .overlay {
                    if focusedQualityFilter == filter {
                        RoundedRectangle(cornerRadius: 5)
                            .strokeBorder(Color.accentColor, lineWidth: 2)
                            .allowsHitTesting(false)
                    }
                }
                .accessibilityLabel("Calidad: \(filter.rawValue)")
                .accessibilityValue(filter.isSelected(in: qualityFilter) ? "Seleccionado" : "No seleccionado")
                .accessibilityAddTraits(filter.isSelected(in: qualityFilter) ? .isSelected : [])
                .help(filter.handDescription)
                .accessibilityHint(filter.handDescription)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(Color.white.opacity(0.07))
    }

    private var bandMeasurement: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Medición espectral · 19–20 kHz").font(.system(size: 12, weight: .semibold))
            if stateStore.selectedAuthorizedMedia == nil {
                Text("Selecciona un archivo FLAC autorizado para medirlo.")
            } else if stateStore.isAnalyzingSelectedMedia {
                Text("Analizando el archivo seleccionado…")
            } else if let measurement = stateStore.selectedSpectrumMeasurement {
                Text("\(SourceCheckBandPresentation(measurement: measurement).value) · \(measurement.windowCount) ventanas · canal 1 · \(Int(measurement.sampleRate)) Hz")
                Text("Potencia media estimada de ventanas Hann muestreadas; no determina si el origen es sin pérdida.")
            } else {
                Text("Medición no disponible para el archivo seleccionado.")
            }
        }
        .font(.system(size: 11))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Fakin' The Funk")
                    .font(.system(size: 20, weight: .semibold))
                Text("Explorador de biblioteca")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.54))
                if let authorizationMessage = authorizationMessage ?? stateOwner.authorizationMessage {
                    Text(authorizationMessage)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.cyan.opacity(0.9))
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
            Spacer()
            Text(stateStore.libraryHeaderCounts(qualityFilter: qualityFilter))
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.58))
        }
    }

    private var libraryTable: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                TextField("Buscar en la biblioteca", text: Binding(
                    get: { stateStore.searchQuery },
                    set: { stateStore.setSearchQuery($0) }
                ))
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 280)
                    .accessibilityLabel("Buscar pistas")
                Spacer(minLength: 0)
            }
            .padding(10)

            ScrollView(.vertical) {
                ScrollView(.horizontal) {
                    VStack(spacing: 0) {
                        columnHeaders
                        ForEach(stateStore.visibleAuthorizedMedia(qualityFilter: qualityFilter), id: \.id) { media in
                            authorizedMediaRow(media)
                        }
                        ForEach(visibleTracks) { track in
                            trackRow(track)
                        }
                        if visibleTracks.isEmpty && stateStore.visibleAuthorizedMedia(qualityFilter: qualityFilter).isEmpty {
                            Text("No hay pistas que coincidan con la búsqueda y el filtro.")
                                .font(.system(size: 12))
                                .foregroundStyle(.white.opacity(0.55))
                                .frame(width: totalTableWidth, height: 90, alignment: .center)
                        }
                    }
                }
                .scrollIndicators(.visible)
            }
            .scrollIndicators(.visible)
        }
    }

    private func authorizedMediaRow(_ media: SourceCheckAuthorizedMediaSummary) -> some View {
        let facts = stateStore.authorizedMediaFacts[media.id]
        let rowID = "authorized-\(media.id)"
        let isSelected = stateStore.selectedAuthorizedMediaID == media.id
        return Button {
            selectAuthorizedMedia(media, using: SourceCheckMediaFolderAuthorizationService())
        } label: {
            HStack(spacing: 0) {
                ForEach(SourceCheckColumn.allCases) { column in
                    Group {
                        if column == .name {
                            Text(media.name)
                                .font(.system(size: 10))
                                .foregroundStyle(.white.opacity(0.9))
                                .lineLimit(1)
                                .help(media.name)
                        } else if column == .status {
                            Text("Calidad sin analizar")
                                .help(facts?.status ?? "Autorizado")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.cyan.opacity(0.9))
                                .lineLimit(1)
                        } else {
                            Text(authorizedMediaValue(media: media, facts: facts, column: column))
                                .font(.system(size: 10))
                                .foregroundStyle(.white.opacity(0.38))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 9)
                    .frame(width: columnWidths.width(for: column), height: 36, alignment: .leading)
                    .overlay(alignment: .trailing) { Rectangle().fill(Color.white.opacity(0.045)).frame(width: 1) }
                }
            }
            .frame(width: totalTableWidth, alignment: .leading)
            .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.055)).frame(height: 1) }
            .modifier(SourceCheckRowHoverFeedback(isSelected: isSelected))
            .overlay {
                if focusedRowID == rowID {
                    Rectangle().stroke(Color.cyan.opacity(0.95), lineWidth: 1.5)
                        .padding(1)
                        .accessibilityHidden(true)
                }
            }
        }
        .contentShape(Rectangle())
        .buttonStyle(SourceCheckPressFeedbackStyle())
        .focused($focusedRowID, equals: rowID)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(media.name), calidad sin analizar, \(facts?.status ?? "autorizado")")
        .accessibilityValue(stateStore.selectedAuthorizedMediaID == media.id ? "Seleccionado" : "No seleccionado")
        .accessibilityAddTraits(stateStore.selectedAuthorizedMediaID == media.id ? .isSelected : [])
        .accessibilityIdentifier("source-check-authorized-media-\(media.id)")
    }

    private func authorizedMediaValue(
        media: SourceCheckAuthorizedMediaSummary,
        facts: SourceCheckAuthorizedMediaFacts?,
        column: SourceCheckColumn
    ) -> String {
        switch column {
        case .name: return media.name
        case .title: return facts?.commonMetadata?.title ?? "—"
        case .artist: return facts?.commonMetadata?.artist ?? "—"
        case .album: return facts?.commonMetadata?.album ?? "—"
        case .bitrate: return "—"
        case .duration:
            guard let info = facts?.flacStreamInfo, info.sampleRate > 0 else { return "—" }
            return formatDuration(Double(info.totalSamples) / Double(info.sampleRate))
        case .actualDuration:
            guard let info = facts?.flacStreamInfo, info.sampleRate > 0 else { return "—" }
            return formatDuration(Double(info.totalSamples) / Double(info.sampleRate))
        case .realBitrate:
            guard let metadata = facts?.fileMetadata,
                  let info = facts?.flacStreamInfo,
                  info.sampleRate > 0,
                  info.totalSamples > 0 else { return "—" }
            let duration = Double(info.totalSamples) / Double(info.sampleRate)
            let kilobitsPerSecond = Double(metadata.size) * 8 / duration / 1_000
            return String(format: "%.0f kb/s", kilobitsPerSecond)
        case .codec: return facts?.flacStreamInfo == nil ? "—" : "FLAC"
        case .sampleRate:
            return facts?.flacStreamInfo.map { "\($0.sampleRate) Hz" } ?? "—"
        case .bitDepth:
            return facts?.flacStreamInfo.map { "\($0.bitsPerSample) bit" } ?? "—"
        case .channels:
            guard let channels = facts?.flacStreamInfo?.channels else { return "—" }
            return "\(channels)"
        case .channelMode:
            guard let channels = facts?.flacStreamInfo?.channels else { return "—" }
            switch channels {
            case 1: return "Mono"
            case 2: return "Estéreo"
            default: return "\(channels) canales"
            }
        case .size:
            return facts?.fileMetadata.map { ByteCountFormatter.string(fromByteCount: $0.size, countStyle: .file) } ?? "—"
        case .modified:
            return facts?.fileMetadata.map { Self.dateFormatter.string(from: $0.modifiedAt) } ?? "—"
        case .folder: return facts?.displayFolderName ?? "—"
        case .status: return facts?.status ?? "Autorizado · sin analizar"
        case .notes: return facts?.flacStreamInfo == nil ? "Metadatos parciales" : "Datos reales"
        case .filenameAndPath: return "—"
        case .fileExtension: return facts?.fileExtension ?? "—"
        case .silence, .clipping, .maximumClipping, .replayGainTrack, .replayGainAlbum, .vbr:
            return "—"
        case .genre: return facts?.commonMetadata?.genre ?? "—"
        case .conductor: return "—"
        case .composer: return facts?.commonMetadata?.composer ?? "—"
        case .year: return facts?.commonMetadata?.year ?? "—"
        case .trackNumber: return facts?.commonMetadata?.trackNumber ?? "—"
        case .albumArtist: return facts?.commonMetadata?.albumArtist ?? "—"
        case .vendor: return facts?.commonMetadata?.vendor ?? "—"
        case .bpm: return facts?.commonMetadata?.bpm ?? "—"
        }
    }

    private func formatDuration(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "—" }
        let totalSeconds = Int(seconds.rounded())
        return String(format: "%02d:%02d", totalSeconds / 60, totalSeconds % 60)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter
    }()

    @MainActor
    func selectAuthorizedMedia(_ media: SourceCheckAuthorizedMediaSummary, using service: SourceCheckMediaFolderAuthorizationService) {
        stateOwner.selectAuthorizedMedia(media, using: service)
    }

    private var columnHeaders: some View {
        HStack(spacing: 0) {
            ForEach(SourceCheckColumn.allCases) { column in
                HStack(spacing: 0) {
                    Text(column.label)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(1)
                        .padding(.leading, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Rectangle()
                        .fill(Color.white.opacity(0.18))
                        .frame(width: 5, height: 28)
                        .contentShape(Rectangle().size(width: 12, height: 40))
                        .gesture(
                            DragGesture(minimumDistance: 1)
                                .onChanged { value in
                                    if resizingColumn != column {
                                        resizingColumn = column
                                        resizeOriginWidth = columnWidths.width(for: column)
                                    }
                                    columnWidths.setWidth(resizeOriginWidth + value.translation.width, for: column)
                                }
                                .onEnded { _ in resizingColumn = nil }
                        )
                        .accessibilityElement()
                        .accessibilityLabel("Redimensionar columna \(column.label)")
                        .accessibilityValue("\(Int(columnWidths.width(for: column))) puntos")
                        .accessibilityHint("Usa subir y bajar para cambiar el ancho")
                        .accessibilityAdjustableAction { direction in
                            let delta = direction == .increment ? 12.0 : -12.0
                            columnWidths.setWidth(columnWidths.width(for: column) + delta, for: column)
                        }
                }
                .frame(width: columnWidths.width(for: column), height: 34)
                .background(Color.white.opacity(0.035))
                .overlay(alignment: .trailing) { Rectangle().fill(Color.white.opacity(0.07)).frame(width: 1) }
            }
        }
        .frame(width: totalTableWidth, alignment: .leading)
    }

    private func trackRow(_ track: DemoTrack) -> some View {
        let rowID = "demo-\(track.id)"
        let isSelected = stateStore.selectedSyntheticTrackID == track.id
        return Button { stateStore.selectSyntheticTrack(id: track.id) } label: {
        HStack(spacing: 0) {
            ForEach(SourceCheckColumn.allCases) { column in
                Group {
                    if column == .status {
                        HStack(spacing: 5) {
                            Circle().fill(track.quality.tint).frame(width: 6, height: 6)
                            Text("\(track.quality.rawValue) · demo")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(track.quality.tint)
                        }
                    } else {
                        Text(track.value(for: column))
                            .font(.system(size: 10, design: column == .duration || column == .bitrate ? .monospaced : .default))
                            .foregroundStyle(.white.opacity(column == .name ? 0.9 : 0.67))
                            .lineLimit(1)
                            .help(track.value(for: column))
                    }
                }
                .padding(.horizontal, 9)
                .frame(width: columnWidths.width(for: column), height: 36, alignment: .leading)
                .overlay(alignment: .trailing) { Rectangle().fill(Color.white.opacity(0.045)).frame(width: 1) }
            }
        }
        .frame(width: totalTableWidth, alignment: .leading)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.055)).frame(height: 1) }
        }
        .modifier(SourceCheckRowHoverFeedback(isSelected: isSelected))
        .overlay {
            if focusedRowID == rowID {
                Rectangle().stroke(Color.cyan.opacity(0.95), lineWidth: 1.5)
                    .padding(1)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
        .buttonStyle(SourceCheckPressFeedbackStyle())
        .focused($focusedRowID, equals: rowID)
        .accessibilityLabel("\(track.id), ejemplo sintético")
        .accessibilityValue(stateStore.selectedSyntheticTrackID == track.id ? "Seleccionado" : "No seleccionado")
    }

    private var totalTableWidth: Double {
        SourceCheckColumn.allCases.reduce(0) { $0 + columnWidths.width(for: $1) }
    }
}

struct SourceCheckRowHoverState {
    private(set) var isHovering = false

    mutating func update(isHovering: Bool) {
        self.isHovering = isHovering
    }

    func opacity(isSelected: Bool) -> Double {
        if isSelected { return SourceCheckRowFeedback.selectedOpacity }
        return isHovering ? SourceCheckRowFeedback.hoverOpacity : 0
    }
}

private struct SourceCheckRowHoverFeedback: ViewModifier {
    let isSelected: Bool
    @State private var hover = SourceCheckRowHoverState()

    func body(content: Content) -> some View {
        content
            .background(Color.cyan.opacity(hover.opacity(isSelected: isSelected)))
            .onHover { isHovering in
                withAnimation(.easeInOut(duration: SourceCheckRowFeedback.hoverAnimationDuration)) {
                    hover.update(isHovering: isHovering)
                }
            }
    }
}

enum SourceCheckRowFeedback {
    static let hoverOpacity = 0.22
    static let selectedOpacity = 0.30
    static let hoverAnimationDuration = 0.18
    static let pressedScale = 0.995
    static let pressedAnimationDuration = 0.04
}

struct SourceCheckPressFeedbackStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                if configuration.isPressed { Color.cyan.opacity(0.24) }
            }
            .scaleEffect(configuration.isPressed ? SourceCheckRowFeedback.pressedScale : 1)
            .animation(.linear(duration: SourceCheckRowFeedback.pressedAnimationDuration), value: configuration.isPressed)
    }
}
