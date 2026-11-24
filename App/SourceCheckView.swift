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

    init() {
        mode = .spek
        selectedSyntheticFolder = .allMusic
        searchQuery = ""
        authorizedMedia = []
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
    }

    func visibleAuthorizedMedia() -> [SourceCheckAuthorizedMediaSummary] {
        guard !searchQuery.isEmpty else { return authorizedMedia }
        return authorizedMedia.filter { $0.name.localizedCaseInsensitiveContains(searchQuery) }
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

/// App-lifecycle-owned observable reference shared by the UI and status boundary.
final class SourceCheckStateOwner: ObservableObject {
    @Published private(set) var stateStore = SourceCheckStateStore()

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
        update { $0.recordAuthorizedMedia(media) }
    }

    func replaceStateStore(_ state: SourceCheckStateStore) {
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
            HStack(spacing: 12) {
                Label("Source Check", systemImage: "waveform.path")
                    .font(.system(size: 13, weight: .semibold))
                Spacer(minLength: 8)
                Picker("Modo de Source Check", selection: Binding(
                    get: { stateStore.mode },
                    set: { stateOwner.selectMode($0) }
                )) {
                    ForEach(SourceCheckMode.allCases) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 250)
                .accessibilityLabel("Modo de Source Check")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.black.opacity(0.2))

            Divider().overlay(Color.white.opacity(0.08))

            Group {
                switch stateStore.mode {
                case .spek:
                    SourceCheckSpekDemoView()
                case .fakinTheFunk:
                    SourceCheckFakinView(stateStore: stateStoreBinding)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(red: 0.055, green: 0.071, blue: 0.09))
        .foregroundStyle(Color.white.opacity(0.92))
    }
}

private struct SourceCheckSpekDemoView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Espectrograma de demostración")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
            Text("Vista sintética; no se ha cargado ni analizado audio.")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.48))
            Canvas { context, size in
                let bandHeight = max(size.height / 18, 1)
                for row in 0..<18 {
                    for column in 0..<72 {
                        let phase = Double((row * 17 + column * 29) % 101) / 100
                        let envelope = max(0, 1 - abs(Double(row) - 9) / 11)
                        let strength = phase * envelope
                        let color: Color = strength > 0.72 ? .green : strength > 0.46 ? .cyan : strength > 0.24 ? .blue : .indigo
                        let rect = CGRect(
                            x: CGFloat(column) * size.width / 72,
                            y: CGFloat(row) * bandHeight,
                            width: size.width / 72 + 0.5,
                            height: bandHeight + 0.5
                        )
                        context.fill(Path(rect), with: .color(color.opacity(0.12 + strength * 0.72)))
                    }
                }
            }
            .frame(minHeight: 260)
            .background(Color.black)
            .overlay(Rectangle().stroke(Color.white.opacity(0.12), lineWidth: 1))
            .accessibilityLabel("Espectrograma ilustrativo con datos sintéticos")
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

enum SourceCheckColumn: String, CaseIterable, Identifiable {
    case name, artist, album, duration, bitrate, codec, sampleRate, bitDepth
    case channels, size, modified, folder, status, notes

    var id: Self { self }

    var label: String {
        switch self {
        case .name: "Nombre"
        case .artist: "Artista"
        case .album: "Álbum"
        case .duration: "Duración"
        case .bitrate: "Bitrate"
        case .codec: "Codec"
        case .sampleRate: "Frecuencia"
        case .bitDepth: "Profundidad"
        case .channels: "Canales"
        case .size: "Tamaño"
        case .modified: "Modificado"
        case .folder: "Carpeta"
        case .status: "Estado (demo)"
        case .notes: "Nota"
        }
    }

    var defaultWidth: Double {
        switch self {
        case .name: 210
        case .artist: 140
        case .album: 180
        case .duration: 82
        case .bitrate: 88
        case .codec: 96
        case .sampleRate: 104
        case .bitDepth: 90
        case .channels: 80
        case .size: 90
        case .modified: 130
        case .folder: 190
        case .status: 118
        case .notes: 180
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

private enum DemoQuality: String, CaseIterable {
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

private enum DemoQualityFilter: String, CaseIterable, Identifiable {
    case all = "Todos"
    case healthy = "Correcto"
    case review = "Revisar"
    case poor = "Deficiente"

    var id: Self { self }

    func includes(_ quality: DemoQuality) -> Bool {
        self == .all || rawValue == quality.rawValue
    }
}

private struct DemoTrack: Identifiable {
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
        case .artist: artist
        case .album: album
        case .duration: duration
        case .bitrate: bitrate
        case .codec: codec
        case .sampleRate: sampleRate
        case .bitDepth: bitDepth
        case .channels: channels
        case .size: size
        case .modified: modified
        case .folder: folder
        case .status: quality.rawValue
        case .notes: note
        }
    }
}

struct SourceCheckFakinView: View {
    @Binding private var stateStore: SourceCheckStateStore
    @State private var qualityFilter = DemoQualityFilter.all
    @State private var columnWidths = SourceCheckColumnWidths()
    @State private var resizingColumn: SourceCheckColumn?
    @State private var resizeOriginWidth = 0.0
    @State private var authorizationMessage: String?
    private let folderAuthorizer: any SourceCheckFolderAuthorizing

    init(
        stateStore: Binding<SourceCheckStateStore>,
        folderAuthorizer: (any SourceCheckFolderAuthorizing)? = nil
    ) {
        self._stateStore = stateStore
        self.folderAuthorizer = folderAuthorizer ?? SourceCheckMediaFolderAuthorizationService()
    }

    private let tracks = [
        DemoTrack(id: "After the Signal.wav", artist: "Mira Sol", album: "Night Lines", duration: "04:04", bitrate: "1,411 kb/s", codec: "PCM", sampleRate: "44.1 kHz", bitDepth: "16 bit", channels: "Estéreo", size: "41.2 MB", modified: "2026-10-18", folder: "Música/House", quality: .review, note: "Ejemplo sintético"),
        DemoTrack(id: "Blue Current.flac", artist: "North Arcade", album: "Soft Focus", duration: "03:42", bitrate: "921 kb/s", codec: "FLAC", sampleRate: "48 kHz", bitDepth: "24 bit", channels: "Estéreo", size: "25.7 MB", modified: "2026-10-12", folder: "Música/House", quality: .healthy, note: "Ejemplo sintético"),
        DemoTrack(id: "Glass Harbor.mp3", artist: "Lena Vale", album: "Low Tide", duration: "05:16", bitrate: "320 kb/s", codec: "MP3", sampleRate: "44.1 kHz", bitDepth: "—", channels: "Estéreo", size: "12.1 MB", modified: "2026-09-29", folder: "Música/Techno", quality: .poor, note: "Origen desconocido"),
        DemoTrack(id: "Open Circuit.aiff", artist: "Signal Bloom", album: "Patterns", duration: "06:08", bitrate: "2,304 kb/s", codec: "PCM", sampleRate: "48 kHz", bitDepth: "24 bit", channels: "Estéreo", size: "101.3 MB", modified: "2026-10-03", folder: "Música/Techno", quality: .healthy, note: "Ejemplo sintético"),
        DemoTrack(id: "Paper Moons.m4a", artist: "Cleo North", album: "Paper Moons", duration: "03:58", bitrate: "256 kb/s", codec: "AAC", sampleRate: "44.1 kHz", bitDepth: "—", channels: "Estéreo", size: "7.4 MB", modified: "2026-09-14", folder: "Descargas", quality: .review, note: "Origen desconocido")
    ]

    private var visibleTracks: [DemoTrack] {
        tracks.filter { track in
            let matchesSearch = stateStore.searchQuery.isEmpty || "\(track.id) \(track.artist) \(track.album)".localizedCaseInsensitiveContains(stateStore.searchQuery)
            return stateStore.selectedSyntheticFolder.contains(trackFolder: track.folder) && matchesSearch && qualityFilter.includes(track.quality)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            HStack(spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.cyan)
                    .accessibilityHidden(true)
                Text("Biblioteca y estados de demostración: los valores no proceden de un análisis de audio.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.72))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cyan.opacity(0.08), in: RoundedRectangle(cornerRadius: 7))

            HStack(spacing: 0) {
                folderSidebar
                    .frame(width: 216)
                    .frame(maxHeight: .infinity, alignment: .topLeading)
                    .background(Color.black.opacity(0.26))
                Rectangle()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 1)
                libraryTable
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color.black.opacity(0.16), in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Fakin' The Funk")
                    .font(.system(size: 20, weight: .semibold))
                Text("Explorador de biblioteca")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.54))
                if let authorizationMessage {
                    Text(authorizationMessage)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.cyan.opacity(0.9))
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
            Spacer()
            Button("Autorizar carpeta") {
                do {
                    let media = try folderAuthorizer.authorizeFolder()
                    stateStore.recordAuthorizedMedia(media)
                    authorizationMessage = media.isEmpty
                        ? "No se encontraron archivos de audio compatibles."
                        : "Carpeta autorizada: \(media.count) archivo(s)."
                } catch let error as SourceCheckMediaAuthorizationError {
                    authorizationMessage = switch error {
                    case .cancelled: "Autorización cancelada."
                    case .invalidFolder: "La selección no es una carpeta válida."
                    case .unauthorized: "No se pudo obtener acceso a la carpeta."
                    case .unavailable: "La autorización no está disponible."
                    }
                } catch {
                    authorizationMessage = "La autorización no está disponible."
                }
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Autorizar carpeta de audio")
            Text("\(visibleTracks.count) pistas de ejemplo")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.58))
        }
    }

    private var folderSidebar: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Biblioteca", systemImage: "books.vertical")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.bottom, 2)
            Text("EJEMPLOS LOCALES")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(1.05)
                .foregroundStyle(.white.opacity(0.48))
            ForEach(SourceCheckFolder.allCases) { folder in
                Button {
                    stateStore.selectSyntheticFolder(folder)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: folder.symbol)
                            .frame(width: 14)
                            .accessibilityHidden(true)
                        Text(folder.label)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        if stateStore.selectedSyntheticFolder == folder {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .accessibilityHidden(true)
                        }
                    }
                        .font(.system(size: 11, weight: stateStore.selectedSyntheticFolder == folder ? .semibold : .regular))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(stateStore.selectedSyntheticFolder == folder ? Color.cyan.opacity(0.19) : .clear, in: RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .foregroundStyle(stateStore.selectedSyntheticFolder == folder ? Color.cyan : Color.white.opacity(0.74))
                .accessibilityLabel("\(folder.label), carpeta de ejemplo local")
                .accessibilityValue(stateStore.selectedSyntheticFolder == folder ? "Seleccionada" : "No seleccionada")
                .accessibilityAddTraits(stateStore.selectedSyntheticFolder == folder ? .isSelected : [])
                .accessibilityIdentifier("source-check-folder-\(folder.rawValue)")
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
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
                Picker("Estado de demostración", selection: $qualityFilter) {
                    ForEach(DemoQualityFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .frame(width: 150)
                Spacer(minLength: 0)
            }
            .padding(10)

            ScrollView(.vertical) {
                ScrollView(.horizontal) {
                    VStack(spacing: 0) {
                        columnHeaders
                        ForEach(stateStore.visibleAuthorizedMedia(), id: \.id) { media in
                            authorizedMediaRow(media)
                        }
                        ForEach(visibleTracks) { track in
                            trackRow(track)
                        }
                        if visibleTracks.isEmpty && stateStore.visibleAuthorizedMedia().isEmpty {
                            Text("No hay pistas que coincidan con la búsqueda.")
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
                        Text("Autorizado · sin analizar")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.cyan.opacity(0.9))
                            .lineLimit(1)
                    } else {
                        Text("—")
                            .font(.system(size: 10))
                            .foregroundStyle(.white.opacity(0.38))
                    }
                }
                .padding(.horizontal, 9)
                .frame(width: columnWidths.width(for: column), height: 36, alignment: .leading)
                .overlay(alignment: .trailing) { Rectangle().fill(Color.white.opacity(0.045)).frame(width: 1) }
            }
        }
        .frame(width: totalTableWidth, alignment: .leading)
        .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.055)).frame(height: 1) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(media.name), autorizado, sin analizar")
        .accessibilityIdentifier("source-check-authorized-media-\(media.id)")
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

    private var totalTableWidth: Double {
        SourceCheckColumn.allCases.reduce(0) { $0 + columnWidths.width(for: $1) }
    }
}
