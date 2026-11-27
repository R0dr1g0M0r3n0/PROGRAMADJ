import AppKit
import AVFoundation
import AudioToolbox
import Foundation
import Darwin
import UniformTypeIdentifiers

@MainActor
protocol SourceCheckMediaFolderPicking {
    func chooseFolder() -> URL?
}

@MainActor
protocol SourceCheckMediaFilePicking {
    func chooseFile() -> URL?
}

private enum SourceCheckSupportedMedia {
    static let extensions: Set<String> = ["aif", "aiff", "caf", "flac", "m4a", "mp3", "wav"]
}

private func sourceCheckAnalyzeFLACDescriptor(_ descriptor: Int32, maximumFrames: Int64) throws -> [[Float]] {
    var before = stat()
    var magic = [UInt8](repeating: 0, count: 4)
    guard fstat(descriptor, &before) == 0, before.st_size >= 42,
          pread(descriptor, &magic, 4, 0) == 4, magic == [0x66, 0x4c, 0x61, 0x43] else {
        throw SourceCheckMetadataError.invalidFile
    }
    let context = SourceCheckAudioReadContext(descriptor: descriptor, size: before.st_size, isCancelled: { Task.isCancelled })
    let pointer = Unmanaged.passUnretained(context).toOpaque()
    var file: AudioFileID?
    guard AudioFileOpenWithCallbacks(pointer, sourceCheckAudioRead, nil, sourceCheckAudioSize, nil, kAudioFileFLACType, &file) == noErr,
          let file else {
        if Task.isCancelled { throw CancellationError() }
        throw SourceCheckMetadataError.invalidFile
    }
    defer { AudioFileClose(file) }
    var ext: ExtAudioFileRef?
    guard ExtAudioFileWrapAudioFileID(file, false, &ext) == noErr, let ext else {
        throw SourceCheckMetadataError.invalidFile
    }
    defer { ExtAudioFileDispose(ext) }
    var source = AudioStreamBasicDescription()
    var propertySize = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
    guard ExtAudioFileGetProperty(ext, kExtAudioFileProperty_FileDataFormat, &propertySize, &source) == noErr,
          source.mSampleRate > 0, source.mSampleRate <= 655350,
          (1...8).contains(source.mChannelsPerFrame) else { throw SourceCheckMetadataError.invalidFile }
    var frameLength: Int64 = 0
    propertySize = UInt32(MemoryLayout<Int64>.size)
    guard ExtAudioFileGetProperty(ext, kExtAudioFileProperty_FileLengthFrames, &propertySize, &frameLength) == noErr,
          frameLength > 0, frameLength <= maximumFrames else { throw SourceCheckMetadataError.invalidFile }
    let channels = Int(source.mChannelsPerFrame)
    var client = AudioStreamBasicDescription(mSampleRate: source.mSampleRate, mFormatID: kAudioFormatLinearPCM,
        mFormatFlags: kAudioFormatFlagsNativeFloatPacked,
        mBytesPerPacket: UInt32(channels * 4), mFramesPerPacket: 1,
        mBytesPerFrame: UInt32(channels * 4), mChannelsPerFrame: UInt32(channels),
        mBitsPerChannel: 32, mReserved: 0)
    guard ExtAudioFileSetProperty(ext, kExtAudioFileProperty_ClientDataFormat,
          UInt32(MemoryLayout<AudioStreamBasicDescription>.size), &client) == noErr else {
        throw SourceCheckMetadataError.unavailable
    }
    let fftSize = frameLength >= 2048 ? 2048 : 512
    let maximumColumns = 2048
    let denseWindowLimit = Int64(fftSize + 256 * (maximumColumns - 1))
    let usesDenseWindows = frameLength <= denseWindowLimit
    let spectrum = try SourceCheckStreamingSpectrum(
        fftSize: fftSize,
        hopSize: usesDenseWindows ? 256 : fftSize,
        maxColumns: maximumColumns,
        channels: channels
    )
    let sparseBlockStride = usesDenseWindows
        ? 1
        : max(1, Int(ceil(Double(frameLength) / Double(fftSize * maximumColumns))))
    let chunkFrames = 4096
    var samples = [Float](repeating: 0, count: chunkFrames * channels)
    var total: Int64 = 0
    while total < frameLength {
        if Task.isCancelled { throw CancellationError() }
        var frames = UInt32(min(Int64(chunkFrames), frameLength - total))
        let status = samples.withUnsafeMutableBytes { bytes -> OSStatus in
            var list = AudioBufferList(mNumberBuffers: 1, mBuffers: AudioBuffer(mNumberChannels: UInt32(channels), mDataByteSize: UInt32(bytes.count), mData: bytes.baseAddress))
            return ExtAudioFileRead(ext, &frames, &list)
        }
        if Task.isCancelled { throw CancellationError() }
        guard status == noErr, !context.readFailed, frames > 0 else { throw SourceCheckMetadataError.invalidFile }
        let decodedFrames = Int(frames)
        if usesDenseWindows {
            try spectrum.append(Array(samples.prefix(decodedFrames * channels)), isCancelled: { Task.isCancelled })
        } else {
            let blocks = decodedFrames / fftSize
            let blockBase = Int(total / Int64(fftSize))
            for block in 0..<blocks where (blockBase + block) % sparseBlockStride == 0 {
                let start = block * fftSize * channels
                let end = start + fftSize * channels
                try spectrum.append(Array(samples[start..<end]), isCancelled: { Task.isCancelled })
            }
        }
        total += Int64(frames)
    }
    var after = stat()
    guard fstat(descriptor, &after) == 0, before.st_size == after.st_size,
          before.st_mtimespec.tv_sec == after.st_mtimespec.tv_sec,
          before.st_mtimespec.tv_nsec == after.st_mtimespec.tv_nsec,
          before.st_ctimespec.tv_sec == after.st_ctimespec.tv_sec,
          before.st_ctimespec.tv_nsec == after.st_ctimespec.tv_nsec else { throw SourceCheckMetadataError.invalidFile }
    return spectrum.columns
}

@MainActor
final class SystemSourceCheckMediaFilePicker: SourceCheckMediaFilePicking {
    static var allowedContentTypes: [UTType] {
        SourceCheckSupportedMedia.extensions.sorted().compactMap { UTType(filenameExtension: $0) }
    }

    func chooseFile() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = Self.allowedContentTypes
        panel.prompt = "Autorizar archivo"
        panel.message = "Selecciona un archivo de audio compatible."
        return panel.runModal() == .OK ? panel.url : nil
    }
}

@MainActor
protocol SourceCheckMediaBookmarkAccessing {
    func beginAccess(to url: URL) throws
    func endAccess(to url: URL)
    func createBookmark(for url: URL) throws -> Data
    func createReadOnlyBookmark(for url: URL) throws -> Data
    func resolveBookmark(_ data: Data) throws -> URL
}

extension SourceCheckMediaBookmarkAccessing {
    func createReadOnlyBookmark(for url: URL) throws -> Data { try createBookmark(for: url) }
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

    func resolveBookmark(_ data: Data) throws -> URL {
        var stale = false
        let resolved: URL? = try URL(resolvingBookmarkData: data, options: [.withSecurityScope, .withoutUI], relativeTo: nil, bookmarkDataIsStale: &stale)
        guard let url = resolved, !stale, url.isFileURL else { throw SourceCheckMediaAuthorizationError.unavailable }
        return url
    }

    func createReadOnlyBookmark(for url: URL) throws -> Data {
        do {
            return try url.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess], includingResourceValuesForKeys: nil, relativeTo: nil)
        } catch { throw SourceCheckMediaAuthorizationError.unavailable }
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
    case invalidFile
    case unauthorized
    case unavailable
}

struct SourceCheckFileMetadata: Equatable {
    let size: Int64
    let modifiedAt: Date
}

struct SourceCheckCommonAudioMetadata: Equatable {
    var title: String?
    var artist: String?
    var album: String?
    var genre: String?
    var year: String?
    var trackNumber: String?
    var albumArtist: String?
    var composer: String?
    var bpm: String?
    var vendor: String?
}

struct SourceCheckFLACStreamInfo: Equatable {
    let sampleRate: Int
    let channels: Int
    let bitsPerSample: Int
    let totalSamples: UInt64
}

enum SourceCheckMetadataError: Error, Equatable {
    case staleSelection, denied, missing, invalidFile, unavailable

    var message: String {
        switch self {
        case .staleSelection: return "La selección ya no está autorizada."
        case .denied: return "No se puede acceder al elemento autorizado."
        case .missing: return "El archivo seleccionado ya no existe."
        case .invalidFile: return "El elemento seleccionado no es un archivo regular."
        case .unavailable: return "No se pudieron obtener los metadatos."
        }
    }
}

struct SourceCheckDecodedFormat {
    let sampleRate: Double
    let channels: Int
}

// Single-owner streaming accumulator. Discard the entire instance after any error.
final class SourceCheckStreamingSpectrum {
    private let size: Int
    private let hop: Int
    private let limit: Int
    private let channels: Int
    private var pending: [Float] = []
    private(set) var columns: [[Float]] = []

    init(fftSize: Int, hopSize: Int, maxColumns: Int, channels: Int) throws {
        guard (64...4096).contains(fftSize), fftSize.nonzeroBitCount == 1,
              (1...fftSize).contains(hopSize), (1...4096).contains(maxColumns),
              (1...8).contains(channels), fftSize * maxColumns <= 4_194_304 else {
            throw SourceCheckMetadataError.unavailable
        }
        size = fftSize; hop = hopSize; limit = maxColumns; self.channels = channels
    }

    func append(_ interleaved: [Float], isCancelled: () -> Bool = { false }) throws {
        guard interleaved.count % channels == 0, interleaved.count <= 8192 * channels else {
            throw SourceCheckMetadataError.unavailable
        }
        for frame in stride(from: 0, to: interleaved.count, by: channels) {
            if isCancelled() { throw CancellationError() }
            var sample: Float = 0
            for channel in 0..<channels {
                let value = interleaved[frame + channel]
                guard value.isFinite else { throw SourceCheckMetadataError.invalidFile }
                sample += value / Float(channels)
            }
            pending.append(sample)
            if pending.count == size {
                guard columns.count < limit else { throw SourceCheckMetadataError.unavailable }
                columns.append(transform(pending))
                pending.removeFirst(hop)
            }
        }
    }

    private func transform(_ samples: [Float]) -> [Float] {
        var real = [Double](repeating: 0, count: size)
        var imag = real
        let bits = size.trailingZeroBitCount
        for i in 0..<size {
            var reversed = 0, v = i
            for _ in 0..<bits { reversed = (reversed << 1) | (v & 1); v >>= 1 }
            real[reversed] = Double(samples[i]) * (0.5 - 0.5 * cos(2 * .pi * Double(i) / Double(size - 1)))
        }
        var length = 2
        while length <= size {
            let angle = -2 * Double.pi / Double(length)
            for start in stride(from: 0, to: size, by: length) {
                for j in 0..<(length / 2) {
                    let c = cos(angle * Double(j)), s = sin(angle * Double(j))
                    let even = start + j, odd = even + length / 2
                    let tr = c * real[odd] - s * imag[odd]
                    let ti = s * real[odd] + c * imag[odd]
                    real[odd] = real[even] - tr; imag[odd] = imag[even] - ti
                    real[even] += tr; imag[even] += ti
                }
            }
            length *= 2
        }
        return (0...(size / 2)).map { Float(hypot(real[$0], imag[$0]) / Double(size)) }
    }
}

// Mean-square power from the linear, Hann-windowed FFT/N columns above.
// Bands include their lower bin center and exclude their upper one, except Nyquist.
enum SourceCheckBandPower {
    static func measure(columns: [[Float]], sampleRate: Double, lowerHz: Double, upperHz: Double) -> Double? {
        guard sampleRate.isFinite, sampleRate > 0, lowerHz.isFinite, upperHz.isFinite,
              lowerHz >= 0, lowerHz < upperHz, upperHz <= sampleRate / 2,
              let first = columns.first, (33...2049).contains(first.count) else { return nil }
        let size = (first.count - 1) * 2
        guard size.nonzeroBitCount == 1,
              columns.allSatisfy({ $0.count == first.count && $0.allSatisfy { $0.isFinite && $0 >= 0 } }) else { return nil }

        let bins = (0..<first.count).filter { bin in
            let frequency = Double(bin) * (sampleRate / Double(size))
            return frequency >= lowerHz && (frequency < upperHz || (bin == size / 2 && upperHz == sampleRate / 2))
        }
        guard !bins.isEmpty else { return nil }
        // Parseval: interior bins represent positive and negative frequencies.
        // Divide by the mean square of the exact symmetric Hann window.
        let windowPower = 3.0 * Double(size - 1) / (8.0 * Double(size))
        var total = 0.0
        for column in columns {
            for bin in bins {
                let magnitude = Double(column[bin])
                total += magnitude * magnitude * (bin == 0 || bin == size / 2 ? 1 : 2)
            }
        }
        let result = total / Double(columns.count) / windowPower
        return result.isFinite ? result : nil
    }
}

private final class SourceCheckAudioReadContext {
    let descriptor: Int32
    let size: Int64
    let isCancelled: () -> Bool
    var readFailed = false
    init(descriptor: Int32, size: Int64, isCancelled: @escaping () -> Bool) {
        self.descriptor = descriptor
        self.size = size
        self.isCancelled = isCancelled
    }
}

private let sourceCheckAudioRead: AudioFile_ReadProc = { opaque, position, requested, buffer, actual in
    let context = Unmanaged<SourceCheckAudioReadContext>.fromOpaque(opaque).takeUnretainedValue()
    actual.pointee = 0
    guard !context.isCancelled(), position >= 0 else { context.readFailed = true; return -1 }
    let result = pread(context.descriptor, buffer, Int(requested), off_t(position))
    guard result >= 0 else { context.readFailed = true; return -1 }
    actual.pointee = UInt32(result)
    return noErr
}

private let sourceCheckAudioSize: AudioFile_GetSizeProc = { opaque in
    Unmanaged<SourceCheckAudioReadContext>.fromOpaque(opaque).takeUnretainedValue().size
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

    private struct StoredFile: Codable {
        let id: String
        let bookmark: Data
        let name: String
    }
    private static let fileStorageKey = "com.audioforge.studio.source-check.authorized-files.v1"


    private let filePicker: SourceCheckMediaFilePicking
    private let folderPicker: SourceCheckMediaFolderPicking
    private let bookmarkAccess: SourceCheckMediaBookmarkAccessing
    private let defaults: UserDefaults

    init(
        folderPicker: SourceCheckMediaFolderPicking? = nil,
        filePicker: SourceCheckMediaFilePicking? = nil,
        bookmarkAccess: SourceCheckMediaBookmarkAccessing? = nil,
        defaults: UserDefaults = .standard
    ) {
        self.folderPicker = folderPicker ?? SystemSourceCheckMediaFolderPicker()
        self.filePicker = filePicker ?? SystemSourceCheckMediaFilePicker()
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

    func authorizeFile() throws -> SourceCheckAuthorizedMediaSummary {
        guard let url = filePicker.chooseFile() else { throw SourceCheckMediaAuthorizationError.cancelled }
        guard url.isFileURL, SourceCheckSupportedMedia.extensions.contains(url.pathExtension.lowercased()) else {
            throw SourceCheckMediaAuthorizationError.invalidFile
        }
        do {
            try bookmarkAccess.beginAccess(to: url)
            defer { bookmarkAccess.endAccess(to: url) }
            var info = stat()
            guard lstat(url.path, &info) == 0, info.st_mode & S_IFMT == S_IFREG else {
                throw SourceCheckMediaAuthorizationError.invalidFile
            }
            let record = StoredFile(id: UUID().uuidString.lowercased(), bookmark: try bookmarkAccess.createReadOnlyBookmark(for: url), name: url.deletingPathExtension().lastPathComponent)
            var records = loadStoredFiles()
            records.append(record)
            defaults.set(try PropertyListEncoder().encode(records), forKey: Self.fileStorageKey)
            return SourceCheckAuthorizedMediaSummary(id: record.id, name: record.name)
        } catch let error as SourceCheckMediaAuthorizationError { throw error }
        catch { throw SourceCheckMediaAuthorizationError.unavailable }
    }

    private func loadStoredFiles() -> [StoredFile] {
        guard let data = defaults.data(forKey: Self.fileStorageKey),
              let records = try? PropertyListDecoder().decode([StoredFile].self, from: data) else { return [] }
        return records
    }

    private func fileMetadata(_ record: StoredFile) throws -> SourceCheckFileMetadata {
        let url: URL
        do { url = try bookmarkAccess.resolveBookmark(record.bookmark) }
        catch { throw SourceCheckMetadataError.unavailable }
        do { try bookmarkAccess.beginAccess(to: url) }
        catch { throw SourceCheckMetadataError.denied }
        defer { bookmarkAccess.endAccess(to: url) }
        var info = stat()
        guard lstat(url.path, &info) == 0 else {
            switch errno {
            case ENOENT: throw SourceCheckMetadataError.missing
            case EACCES, EPERM: throw SourceCheckMetadataError.denied
            default: throw SourceCheckMetadataError.unavailable
            }
        }
        guard info.st_mode & S_IFMT == S_IFREG else { throw SourceCheckMetadataError.invalidFile }
        return Self.metadata(from: info)
    }

    private static func metadata(from info: stat) -> SourceCheckFileMetadata {
        SourceCheckFileMetadata(size: info.st_size, modifiedAt: Date(timeIntervalSince1970: Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1_000_000_000))
    }

    func metadata(for id: String) throws -> SourceCheckFileMetadata {
        let files = loadStoredFiles().filter { $0.id == id }
        let folders = loadStoredMedia().filter { $0.id == id }
        guard files.count + folders.count == 1 else { throw SourceCheckMetadataError.staleSelection }
        if let file = files.first { return try fileMetadata(file) }

        let matches = folders
        guard matches.count == 1, let record = matches.first else { throw SourceCheckMetadataError.staleSelection }
        let name = record.relativePath
        guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.utf8.contains(0) else {
            throw SourceCheckMetadataError.invalidFile
        }
        let folder: URL
        do { folder = try bookmarkAccess.resolveBookmark(record.folderBookmark) }
        catch { throw SourceCheckMetadataError.unavailable }
        do { try bookmarkAccess.beginAccess(to: folder) }
        catch { throw SourceCheckMetadataError.denied }
        defer { bookmarkAccess.endAccess(to: folder) }
        let descriptor = open(folder.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard descriptor >= 0 else {
            throw errno == EACCES || errno == EPERM ? SourceCheckMetadataError.denied : .unavailable
        }
        defer { close(descriptor) }
        var info = stat()
        guard fstatat(descriptor, name, &info, AT_SYMLINK_NOFOLLOW) == 0 else {
            switch errno {
            case ENOENT: throw SourceCheckMetadataError.missing
            case EACCES, EPERM: throw SourceCheckMetadataError.denied
            default: throw SourceCheckMetadataError.unavailable
            }
        }
        guard info.st_mode & S_IFMT == S_IFREG else { throw SourceCheckMetadataError.invalidFile }
        return Self.metadata(from: info)
    }

    func displayFacts(for id: String) throws -> SourceCheckAuthorizedMediaDisplayFacts {
        let files = loadStoredFiles().filter { $0.id == id }
        let folders = loadStoredMedia().filter { $0.id == id }
        guard files.count + folders.count == 1 else { throw SourceCheckMetadataError.staleSelection }

        let fileURL: URL
        do {
            if let file = files.first {
                fileURL = try bookmarkAccess.resolveBookmark(file.bookmark)
            } else if let record = folders.first {
                let name = record.relativePath
                guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.utf8.contains(0) else {
                    throw SourceCheckMetadataError.invalidFile
                }
                let folderURL = try bookmarkAccess.resolveBookmark(record.folderBookmark)
                fileURL = folderURL.appendingPathComponent(name, isDirectory: false)
            } else {
                throw SourceCheckMetadataError.staleSelection
            }
        } catch let error as SourceCheckMetadataError {
            throw error
        } catch {
            throw SourceCheckMetadataError.unavailable
        }

        guard fileURL.isFileURL else { throw SourceCheckMetadataError.invalidFile }
        do { try bookmarkAccess.beginAccess(to: fileURL) }
        catch { throw SourceCheckMetadataError.denied }
        defer { bookmarkAccess.endAccess(to: fileURL) }

        let parentFolderName = fileURL.deletingLastPathComponent().lastPathComponent
        guard !parentFolderName.isEmpty else { throw SourceCheckMetadataError.unavailable }
        let fileExtension = fileURL.pathExtension
        return SourceCheckAuthorizedMediaDisplayFacts(
            parentFolderName: parentFolderName,
            fileExtension: fileExtension.isEmpty ? nil : fileExtension.lowercased()
        )
    }

    func commonAudioMetadata(for id: String) throws -> SourceCheckCommonAudioMetadata {
        let (descriptor, url) = try openAuthorizedDescriptor(for: id)
        defer {
            close(descriptor)
            bookmarkAccess.endAccess(to: url)
        }

        let asset = AVURLAsset(url: url)
        var result = SourceCheckCommonAudioMetadata()
        for item in asset.commonMetadata {
            guard let value = Self.metadataValue(item) else { continue }
            let key = "\(item.commonKey?.rawValue ?? "") \(item.identifier?.rawValue ?? "")".lowercased()
            if key.contains("title") { result.title = value }
            else if key.contains("artist") && key.contains("album") { result.albumArtist = value }
            else if key.contains("artist") { result.artist = value }
            else if key.contains("album") { result.album = value }
            else if key.contains("genre") || key.contains("type") { result.genre = value }
            else if key.contains("composer") { result.composer = value }
            else if key.contains("track") { result.trackNumber = value }
            else if key.contains("tempo") || key.contains("bpm") { result.bpm = value }
            else if key.contains("vendor") || key.contains("encoder") { result.vendor = value }
            else if key.contains("date") || key.contains("year") { result.year = value }
        }
        return result
    }

    private static func metadataValue(_ item: AVMetadataItem) -> String? {
        if let value = item.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty {
            return value
        }
        if let value = item.numberValue { return value.stringValue }
        if let value = item.dataValue, let string = String(data: value, encoding: .utf8) {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        return nil
    }

    // The receiver gets bounded interleaved Float32 chunks. Discard prior chunks if this throws.
    func decodeFLAC(for id: String, chunkFrames: Int, maximumFrames: Int,
                    isCancelled: @escaping () -> Bool = { false },
                    receive: ([Float]) throws -> Void) throws -> SourceCheckDecodedFormat {
        guard (1...8192).contains(chunkFrames), (1...100_000_000).contains(maximumFrames) else {
            throw SourceCheckMetadataError.unavailable
        }
        return try withAuthorizedDescriptor(for: id) { descriptor in
            guard !isCancelled() else { throw CancellationError() }
            var before = stat()
            var magic = [UInt8](repeating: 0, count: 4)
            guard fstat(descriptor, &before) == 0, before.st_size >= 42,
                  pread(descriptor, &magic, 4, 0) == 4, magic == [0x66, 0x4c, 0x61, 0x43] else {
                throw SourceCheckMetadataError.invalidFile
            }
            let context = SourceCheckAudioReadContext(descriptor: descriptor, size: before.st_size, isCancelled: isCancelled)
            let pointer = Unmanaged.passUnretained(context).toOpaque()
            var file: AudioFileID?
            guard AudioFileOpenWithCallbacks(pointer, sourceCheckAudioRead, nil, sourceCheckAudioSize, nil, kAudioFileFLACType, &file) == noErr,
                  let file = file else {
                if isCancelled() { throw CancellationError() }
                throw SourceCheckMetadataError.invalidFile
            }
            defer { AudioFileClose(file) }
            var ext: ExtAudioFileRef?
            guard ExtAudioFileWrapAudioFileID(file, false, &ext) == noErr, let ext = ext else {
                throw SourceCheckMetadataError.invalidFile
            }
            defer { ExtAudioFileDispose(ext) }
            var source = AudioStreamBasicDescription()
            var propertySize = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
            guard ExtAudioFileGetProperty(ext, kExtAudioFileProperty_FileDataFormat, &propertySize, &source) == noErr,
                  source.mSampleRate > 0, source.mSampleRate <= 655350,
                  (1...8).contains(source.mChannelsPerFrame) else { throw SourceCheckMetadataError.invalidFile }
            let channels = Int(source.mChannelsPerFrame)
            var frameLength: Int64 = 0
            propertySize = UInt32(MemoryLayout<Int64>.size)
            guard ExtAudioFileGetProperty(ext, kExtAudioFileProperty_FileLengthFrames, &propertySize, &frameLength) == noErr,
                  frameLength > 0, frameLength <= maximumFrames else { throw SourceCheckMetadataError.invalidFile }
            var client = AudioStreamBasicDescription(mSampleRate: source.mSampleRate, mFormatID: kAudioFormatLinearPCM,
                mFormatFlags: kAudioFormatFlagsNativeFloatPacked,
                mBytesPerPacket: UInt32(channels * 4), mFramesPerPacket: 1,
                mBytesPerFrame: UInt32(channels * 4), mChannelsPerFrame: UInt32(channels),
                mBitsPerChannel: 32, mReserved: 0)
            guard ExtAudioFileSetProperty(ext, kExtAudioFileProperty_ClientDataFormat,
                  UInt32(MemoryLayout<AudioStreamBasicDescription>.size), &client) == noErr else {
                throw SourceCheckMetadataError.unavailable
            }
            var samples = [Float](repeating: 0, count: chunkFrames * channels)
            var total: Int64 = 0
            while total < frameLength {
                guard !isCancelled() else { throw CancellationError() }
                var frames = UInt32(min(Int64(chunkFrames), frameLength - total))
                let status = samples.withUnsafeMutableBytes { bytes -> OSStatus in
                    var list = AudioBufferList(mNumberBuffers: 1, mBuffers: AudioBuffer(mNumberChannels: UInt32(channels), mDataByteSize: UInt32(bytes.count), mData: bytes.baseAddress))
                    return ExtAudioFileRead(ext, &frames, &list)
                }
                if isCancelled() { throw CancellationError() }
                guard status == noErr, !context.readFailed, frames > 0 else { throw SourceCheckMetadataError.invalidFile }
                total += Int64(frames)
                try receive(Array(samples.prefix(Int(frames) * channels)))
            }
            guard !isCancelled() else { throw CancellationError() }
            var after = stat()
            guard fstat(descriptor, &after) == 0, before.st_size == after.st_size,
                  before.st_mtimespec.tv_sec == after.st_mtimespec.tv_sec,
                  before.st_mtimespec.tv_nsec == after.st_mtimespec.tv_nsec,
                  before.st_ctimespec.tv_sec == after.st_ctimespec.tv_sec,
                  before.st_ctimespec.tv_nsec == after.st_ctimespec.tv_nsec else { throw SourceCheckMetadataError.invalidFile }
            return SourceCheckDecodedFormat(sampleRate: source.mSampleRate, channels: channels)
        }
    }

    func analyzeFLAC(for id: String) async throws -> [[Float]] {
        let (descriptor, url) = try openAuthorizedDescriptor(for: id)
        defer {
            close(descriptor)
            bookmarkAccess.endAccess(to: url)
        }
        let worker = Task.detached(priority: .userInitiated) {
            try sourceCheckAnalyzeFLACDescriptor(descriptor, maximumFrames: 100_000_000)
        }
        return try await withTaskCancellationHandler {
            try await worker.value
        } onCancel: {
            worker.cancel()
        }
    }

    func flacStreamInfo(for id: String) throws -> SourceCheckFLACStreamInfo {
        try withAuthorizedDescriptor(for: id) { descriptor in
            var bytes = [UInt8](repeating: 0, count: 42)
            let count = bytes.withUnsafeMutableBytes { pread(descriptor, $0.baseAddress, $0.count, 0) }
            guard count == 42, Array(bytes[0..<4]) == [0x66, 0x4c, 0x61, 0x43],
                  bytes[4] & 0x7f == 0, bytes[5] == 0, bytes[6] == 0, bytes[7] == 34 else {
                throw SourceCheckMetadataError.invalidFile
            }
            let streamInfo = Array(bytes[18..<28])
            let rate = (Int(streamInfo[0]) << 12) | (Int(streamInfo[1]) << 4) | (Int(streamInfo[2]) >> 4)
            let channels = ((Int(streamInfo[2]) & 0x0e) >> 1) + 1
            let bits = (((Int(streamInfo[2]) & 0x01) << 4) | (Int(streamInfo[3]) >> 4)) + 1
            let totalSamples = (UInt64(streamInfo[3] & 0x0f) << 32)
                | (UInt64(streamInfo[4]) << 24)
                | (UInt64(streamInfo[5]) << 16)
                | (UInt64(streamInfo[6]) << 8)
                | UInt64(streamInfo[7])
            guard rate > 0, rate <= 655350, bits >= 4, bits <= 32 else { throw SourceCheckMetadataError.invalidFile }
            return SourceCheckFLACStreamInfo(sampleRate: rate, channels: channels,
                                             bitsPerSample: bits, totalSamples: totalSamples)
        }
    }

    // A future decoder must consume these bytes without reopening the selected path.
    // This is not a decoder or an integrity check; no result is exposed as analysis.
    func boundedFLACInput(for id: String, maximumBytes: Int, isCancelled: () -> Bool = { false }) throws -> Data {
        guard maximumBytes > 0, maximumBytes <= 16 * 1024 * 1024 else { throw SourceCheckMetadataError.unavailable }
        return try withAuthorizedDescriptor(for: id) { descriptor in
            var before = stat()
            guard fstat(descriptor, &before) == 0, before.st_size >= 42,
                  before.st_size <= maximumBytes else { throw SourceCheckMetadataError.invalidFile }
            let size = Int(before.st_size)
            var data = Data(count: size)
            var offset = 0
            while offset < data.count {
                guard !isCancelled() else { throw CancellationError() }
                let count = data.withUnsafeMutableBytes { buffer in
                    pread(descriptor, buffer.baseAddress!.advanced(by: offset), min(64 * 1024, size - offset), off_t(offset))
                }
                guard count > 0 else { throw SourceCheckMetadataError.unavailable }
                offset += count
            }
            guard !isCancelled() else { throw CancellationError() }
            var after = stat()
            guard fstat(descriptor, &after) == 0, before.st_size == after.st_size,
                  before.st_mtimespec.tv_sec == after.st_mtimespec.tv_sec,
                  before.st_mtimespec.tv_nsec == after.st_mtimespec.tv_nsec,
                  before.st_ctimespec.tv_sec == after.st_ctimespec.tv_sec,
                  before.st_ctimespec.tv_nsec == after.st_ctimespec.tv_nsec,
                  data.prefix(4).elementsEqual([0x66, 0x4c, 0x61, 0x43]) else {
                throw SourceCheckMetadataError.invalidFile
            }
            return data
        }
    }

    private func withAuthorizedDescriptor<T>(for id: String, _ body: (Int32) throws -> T) throws -> T {
        let files = loadStoredFiles().filter { $0.id == id }
        let folders = loadStoredMedia().filter { $0.id == id }
        guard files.count + folders.count == 1 else { throw SourceCheckMetadataError.staleSelection }
        let url: URL
        let relativeName: String?
        do {
            if let record = files.first {
                url = try bookmarkAccess.resolveBookmark(record.bookmark)
                relativeName = nil
            } else if let record = folders.first {
                let name = record.relativePath
                guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.utf8.contains(0) else {
                    throw SourceCheckMetadataError.invalidFile
                }
                url = try bookmarkAccess.resolveBookmark(record.folderBookmark)
                relativeName = name
            } else { throw SourceCheckMetadataError.staleSelection }
        } catch let error as SourceCheckMetadataError { throw error }
        catch { throw SourceCheckMetadataError.unavailable }
        do { try bookmarkAccess.beginAccess(to: url) }
        catch { throw SourceCheckMetadataError.denied }
        defer { bookmarkAccess.endAccess(to: url) }
        let descriptor: Int32
        if let name = relativeName {
            let directory = open(url.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
            guard directory >= 0 else { throw SourceCheckMetadataError.unavailable }
            defer { close(directory) }
            descriptor = openat(directory, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        } else {
            descriptor = open(url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        }
        guard descriptor >= 0 else { throw SourceCheckMetadataError.invalidFile }
        defer { close(descriptor) }
        var info = stat()
        guard fstat(descriptor, &info) == 0, info.st_mode & S_IFMT == S_IFREG else {
            throw SourceCheckMetadataError.invalidFile
        }
        return try body(descriptor)
    }

    private func openAuthorizedDescriptor(for id: String) throws -> (Int32, URL) {
        let files = loadStoredFiles().filter { $0.id == id }
        let folders = loadStoredMedia().filter { $0.id == id }
        guard files.count + folders.count == 1 else { throw SourceCheckMetadataError.staleSelection }
        let url: URL
        let relativeName: String?
        do {
            if let record = files.first {
                url = try bookmarkAccess.resolveBookmark(record.bookmark)
                relativeName = nil
            } else if let record = folders.first {
                let name = record.relativePath
                guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.utf8.contains(0) else {
                    throw SourceCheckMetadataError.invalidFile
                }
                url = try bookmarkAccess.resolveBookmark(record.folderBookmark)
                relativeName = name
            } else { throw SourceCheckMetadataError.staleSelection }
        } catch let error as SourceCheckMetadataError { throw error }
        catch { throw SourceCheckMetadataError.unavailable }
        do { try bookmarkAccess.beginAccess(to: url) }
        catch { throw SourceCheckMetadataError.denied }
        let descriptor: Int32
        if let name = relativeName {
            let directory = open(url.path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
            guard directory >= 0 else {
                bookmarkAccess.endAccess(to: url)
                throw SourceCheckMetadataError.unavailable
            }
            defer { close(directory) }
            descriptor = openat(directory, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        } else {
            descriptor = open(url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        }
        guard descriptor >= 0 else {
            bookmarkAccess.endAccess(to: url)
            throw SourceCheckMetadataError.invalidFile
        }
        var info = stat()
        guard fstat(descriptor, &info) == 0, info.st_mode & S_IFMT == S_IFREG else {
            close(descriptor)
            bookmarkAccess.endAccess(to: url)
            throw SourceCheckMetadataError.invalidFile
        }
        return (descriptor, url)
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
            guard SourceCheckSupportedMedia.extensions.contains(url.pathExtension.lowercased()) else { return false }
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
