import AppKit
import Foundation

@MainActor
protocol SourceCheckMediaFolderPicking {
    func chooseFolder() -> URL?
}

@MainActor
protocol SourceCheckMediaBookmarkAccessing {
    func beginAccess(to url: URL) throws
    func endAccess(to url: URL)
    func createBookmark(for url: URL) throws -> Data
}

@MainActor
final class SystemSourceCheckMediaFolderPicker: SourceCheckMediaFolderPicking {
    func chooseFolder() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Autorizar carpeta"
        panel.message = "Elegí una carpeta que contenga archivos de audio."
        return panel.runModal() == .OK ? panel.url : nil
    }
}

@MainActor
final class SystemSourceCheckMediaBookmarkAccess: SourceCheckMediaBookmarkAccessing {
    func beginAccess(to url: URL) throws {
        guard url.startAccessingSecurityScopedResource() else {
            throw SourceCheckMediaAuthorizationError.unauthorized
        }
    }

    func endAccess(to url: URL) {
        url.stopAccessingSecurityScopedResource()
    }

    func createBookmark(for url: URL) throws -> Data {
        do {
            return try url.bookmarkData(
                options: [.withSecurityScope],
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
        } catch {
            throw SourceCheckMediaAuthorizationError.unavailable
        }
    }
}

enum SourceCheckMediaAuthorizationError: Error, Equatable {
    case cancelled
    case invalidFolder
    case unauthorized
    case unavailable
}

@MainActor
final class SourceCheckMediaFolderAuthorizationService: SourceCheckFolderAuthorizing {
    static let storageKey = "com.audioforge.studio.agent-control.authorized-media.v1"

    private struct StoredMedia: Codable {
        let id: String
        let folderBookmark: Data
        let relativePath: String
        let name: String
    }

    private static let supportedExtensions: Set<String> = ["aif", "aiff", "caf", "m4a", "mp3", "wav"]

    private let folderPicker: SourceCheckMediaFolderPicking
    private let bookmarkAccess: SourceCheckMediaBookmarkAccessing
    private let defaults: UserDefaults

    init(
        folderPicker: SourceCheckMediaFolderPicking? = nil,
        bookmarkAccess: SourceCheckMediaBookmarkAccessing? = nil,
        defaults: UserDefaults = .standard
    ) {
        self.folderPicker = folderPicker ?? SystemSourceCheckMediaFolderPicker()
        self.bookmarkAccess = bookmarkAccess ?? SystemSourceCheckMediaBookmarkAccess()
        self.defaults = defaults
    }

    func authorizeFolder() throws -> [SourceCheckAuthorizedMediaSummary] {
        guard let folderURL = folderPicker.chooseFolder() else {
            throw SourceCheckMediaAuthorizationError.cancelled
        }

        do {
            try bookmarkAccess.beginAccess(to: folderURL)
            defer { bookmarkAccess.endAccess(to: folderURL) }
            return try authorizeFolder(at: folderURL)
        } catch let error as SourceCheckMediaAuthorizationError {
            throw error
        } catch {
            throw SourceCheckMediaAuthorizationError.unavailable
        }
    }

    private func authorizeFolder(at folderURL: URL) throws -> [SourceCheckAuthorizedMediaSummary] {
        guard folderURL.isFileURL,
              let values = try? folderURL.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]),
              values.isDirectory == true,
              values.isSymbolicLink != true else {
            throw SourceCheckMediaAuthorizationError.invalidFolder
        }

        let bookmark = try bookmarkAccess.createBookmark(for: folderURL)
        let contents: [URL]
        do {
            contents = try FileManager.default.contentsOfDirectory(
                at: folderURL,
                includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles, .skipsPackageDescendants]
            )
        } catch {
            throw SourceCheckMediaAuthorizationError.unavailable
        }

        let candidates = contents.filter { url in
            guard Self.supportedExtensions.contains(url.pathExtension.lowercased()) else { return false }
            let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
            return values?.isRegularFile == true && values?.isSymbolicLink != true
        }.sorted {
            $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending
        }

        var records = loadStoredMedia()
        let summaries = candidates.map { fileURL in
            let id = UUID().uuidString.lowercased()
            let name = fileURL.deletingPathExtension().lastPathComponent
            records.append(StoredMedia(id: id, folderBookmark: bookmark, relativePath: fileURL.lastPathComponent, name: name))
            return SourceCheckAuthorizedMediaSummary(id: id, name: name)
        }

        do {
            let data = try PropertyListEncoder().encode(records.sorted { $0.id < $1.id })
            defaults.set(data, forKey: Self.storageKey)
        } catch {
            throw SourceCheckMediaAuthorizationError.unavailable
        }
        return summaries
    }

    private func loadStoredMedia() -> [StoredMedia] {
        guard let data = defaults.data(forKey: Self.storageKey),
              let records = try? PropertyListDecoder().decode([StoredMedia].self, from: data) else {
            return []
        }
        return records
    }
}
