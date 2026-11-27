import AppKit
import AVFoundation
import Foundation
import Darwin
import UniformTypeIdentifiers

@_silgen_name("source_check_flac_decoder_version")
private func sourceCheckFLACDecoderVersion() -> UnsafePointer<CChar>?

@_silgen_name("source_check_flac_decode_fd")
private func sourceCheckFLACDecodeDescriptor(
    _ descriptor: Int32,
    _ maximumFrames: UInt64,
    _ chunkFrames: UInt32,
    _ context: UnsafeMutableRawPointer?,
    _ prepare: @convention(c) (UnsafeMutableRawPointer?, UInt32, UInt32, UInt64) -> Int32,
    _ receive: @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<Float>?, UInt32, UInt32, UInt64) -> Int32,
    _ isCancelled: @convention(c) (UnsafeMutableRawPointer?) -> Int32,
    _ sampleRate: UnsafeMutablePointer<UInt32>?,
    _ channels: UnsafeMutablePointer<UInt32>?,
    _ totalFrames: UnsafeMutablePointer<UInt64>?
) -> Int32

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

    static func contentType(forExtension fileExtension: String) -> UTType? {
        guard fileExtension.lowercased() == "flac" else {
            return UTType(filenameExtension: fileExtension)
        }
        return UTType(importedAs: "org.xiph.flac", conformingTo: .audio)
    }
}

enum SourceCheckFLACDecoder {
    static var runtimeVersion: String {
        guard let version = sourceCheckFLACDecoderVersion() else { return "" }
        return String(cString: version)
    }
}

private final class SourceCheckFLACDecodeContext {
    let chunkFrames: Int
    let maximumFrames: UInt64
    let isCancelled: () -> Bool
    let receive: ([Float]) throws -> Void
    var sampleRate: UInt32 = 0
    var channels: UInt32 = 0
    var totalFrames: UInt64 = 0
    var error: Error?

    init(chunkFrames: Int, maximumFrames: Int, isCancelled: @escaping () -> Bool,
         receive: @escaping ([Float]) throws -> Void) {
        self.chunkFrames = chunkFrames
        self.maximumFrames = UInt64(maximumFrames)
        self.isCancelled = isCancelled
        self.receive = receive
    }
}

@_cdecl("sourceCheckFLACPrepareDecodedSamples")
private func sourceCheckFLACPrepareDecodedSamples(
    _ rawContext: UnsafeMutableRawPointer?,
    _ sampleRate: UInt32,
    _ channels: UInt32,
    _ totalFrames: UInt64
) -> Int32 {
    guard let rawContext else { return 0 }
    let context = Unmanaged<SourceCheckFLACDecodeContext>.fromOpaque(rawContext).takeUnretainedValue()
    guard sampleRate > 0, sampleRate <= 655_350, (1...8).contains(channels),
          totalFrames > 0, totalFrames <= context.maximumFrames else {
        context.error = SourceCheckMetadataError.invalidFile
        return 0
    }
    context.sampleRate = sampleRate
    context.channels = channels
    context.totalFrames = totalFrames
    return 1
}

@_cdecl("sourceCheckFLACReceiveDecodedSamples")
private func sourceCheckFLACReceiveDecodedSamples(
    _ rawContext: UnsafeMutableRawPointer?,
    _ samples: UnsafePointer<Float>?,
    _ frames: UInt32,
    _ channels: UInt32,
    _ startFrame: UInt64
) -> Int32 {
    guard let rawContext, let samples else { return 0 }
    let context = Unmanaged<SourceCheckFLACDecodeContext>.fromOpaque(rawContext).takeUnretainedValue()
    guard !context.isCancelled() else { return 0 }
    guard frames > 0, Int(frames) <= context.chunkFrames, channels == context.channels,
          startFrame <= context.totalFrames, UInt64(frames) <= context.totalFrames - startFrame else {
        context.error = SourceCheckMetadataError.invalidFile
        return 0
    }
    do {
        let sampleCount = Int(frames) * Int(channels)
        try context.receive(Array(UnsafeBufferPointer(start: samples, count: sampleCount)))
        return 1
    } catch {
        context.error = error
        return 0
    }
}

@_cdecl("sourceCheckFLACIsDecodeCancelled")
private func sourceCheckFLACIsDecodeCancelled(_ rawContext: UnsafeMutableRawPointer?) -> Int32 {
    guard let rawContext else { return 1 }
    let context = Unmanaged<SourceCheckFLACDecodeContext>.fromOpaque(rawContext).takeUnretainedValue()
    return context.isCancelled() ? 1 : 0
}

private final class SourceCheckFLACSpectrumContext {
    var spectrum: SourceCheckStreamingSpectrum?
    var firstChannelSpectrum: SourceCheckStreamingSpectrum?
    var sampleRate: UInt32 = 0
    var error: Error?
    var isCancelled: () -> Bool = { Task.isCancelled }
    var fftSize = 0
    var sparseBlockStride: UInt64 = 1
    var usesDenseWindows = true
    var sparseWindow: [Float] = []
}

@_cdecl("sourceCheckFLACPrepareSpectrum")
private func sourceCheckFLACPrepareSpectrum(
    _ rawContext: UnsafeMutableRawPointer?,
    _ sampleRate: UInt32,
    _ channels: UInt32,
    _ totalFrames: UInt64
) -> Int32 {
    guard let rawContext, sampleRate > 0, sampleRate <= 655_350,
          (1...8).contains(channels), totalFrames > 0, totalFrames <= 100_000_000 else { return 0 }
    let context = Unmanaged<SourceCheckFLACSpectrumContext>.fromOpaque(rawContext).takeUnretainedValue()
    let fftSize = totalFrames >= 2048 ? 2048 : 512
    let denseWindowLimit = UInt64(fftSize + 256 * (2048 - 1))
    let usesDenseWindows = totalFrames <= denseWindowLimit
    let sparseBlockStride = usesDenseWindows
        ? 1
        : max(1, Int(ceil(Double(totalFrames) / Double(fftSize * 2048))))
    do {
        context.spectrum = try SourceCheckStreamingSpectrum(
            fftSize: fftSize,
            hopSize: usesDenseWindows ? 256 : fftSize,
            maxColumns: 2048,
            channels: Int(channels)
        )
        context.firstChannelSpectrum = try SourceCheckStreamingSpectrum(
            fftSize: fftSize, hopSize: usesDenseWindows ? 256 : fftSize,
            maxColumns: 2048, channels: Int(channels), firstChannelOnly: true
        )
        context.sampleRate = sampleRate
        context.fftSize = fftSize
        context.sparseBlockStride = UInt64(sparseBlockStride)
        context.usesDenseWindows = usesDenseWindows
        context.sparseWindow.reserveCapacity(fftSize * Int(channels))
        return 1
    } catch {
        context.error = error
        return 0
    }
}

@_cdecl("sourceCheckFLACReceiveSpectrumSamples")
private func sourceCheckFLACReceiveSpectrumSamples(
    _ rawContext: UnsafeMutableRawPointer?,
    _ samples: UnsafePointer<Float>?,
    _ frames: UInt32,
    _ channels: UInt32,
    _ startFrame: UInt64
) -> Int32 {
    guard let rawContext, let samples, frames > 0, (1...8).contains(channels) else { return 0 }
    let context = Unmanaged<SourceCheckFLACSpectrumContext>.fromOpaque(rawContext).takeUnretainedValue()
    guard let spectrum = context.spectrum, let firstChannelSpectrum = context.firstChannelSpectrum, !context.isCancelled() else { return 0 }
    do {
        if context.usesDenseWindows {
            let chunk = Array(UnsafeBufferPointer(start: samples, count: Int(frames) * Int(channels)))
            try spectrum.append(chunk, isCancelled: context.isCancelled)
            try firstChannelSpectrum.append(chunk, isCancelled: context.isCancelled)
        } else {
            for frame in 0..<Int(frames) {
                if context.isCancelled() { throw CancellationError() }
                let absoluteFrame = startFrame + UInt64(frame)
                let block = absoluteFrame / UInt64(context.fftSize)
                guard block % context.sparseBlockStride == 0 else { continue }
                let sampleStart = frame * Int(channels)
                context.sparseWindow.append(contentsOf: UnsafeBufferPointer(
                    start: samples.advanced(by: sampleStart), count: Int(channels)))
                if absoluteFrame % UInt64(context.fftSize) == UInt64(context.fftSize - 1) {
                    try spectrum.append(context.sparseWindow, isCancelled: context.isCancelled)
                    try firstChannelSpectrum.append(context.sparseWindow, isCancelled: context.isCancelled)
                    context.sparseWindow.removeAll(keepingCapacity: true)
                }
            }
        }
        return 1
    } catch {
        context.error = error
        return 0
    }
}

@_cdecl("sourceCheckFLACIsCancelled")
private func sourceCheckFLACIsCancelled(_ rawContext: UnsafeMutableRawPointer?) -> Int32 {
    guard let rawContext else { return 1 }
    let context = Unmanaged<SourceCheckFLACSpectrumContext>.fromOpaque(rawContext).takeUnretainedValue()
    return context.isCancelled() ? 1 : 0
}

struct SourceCheckSpectrumMeasurement {
    let sampleRate: Double
    let windowCount: Int
    let bandPower: Double?
    let displayColumns: [[Float]]

    init(columns: [[Float]], sampleRate: Double, displayColumns: [[Float]]? = nil,
         measureBand: ([[Float]], Double) -> Double? = { columns, rate in
             SourceCheckBandPower.measure(columns: columns, sampleRate: rate, lowerHz: 19_000, upperHz: 20_000)
         }) {
        self.sampleRate = sampleRate
        self.windowCount = columns.count
        self.bandPower = measureBand(columns, sampleRate)
        self.displayColumns = displayColumns ?? columns
    }
}

private func sourceCheckAnalyzeFLACDescriptor(_ descriptor: Int32, maximumFrames: Int64) throws -> SourceCheckSpectrumMeasurement {
    var before = stat()
    var magic = [UInt8](repeating: 0, count: 4)
    guard fstat(descriptor, &before) == 0, before.st_size >= 42,
          pread(descriptor, &magic, 4, 0) == 4, magic == [0x66, 0x4c, 0x61, 0x43] else {
        throw SourceCheckMetadataError.invalidFile
    }
    let context = SourceCheckFLACSpectrumContext()
    let pointer = Unmanaged.passUnretained(context).toOpaque()
    var sampleRate: UInt32 = 0
    var channels: UInt32 = 0
    var frameLength: UInt64 = 0
    let status = sourceCheckFLACDecodeDescriptor(
        descriptor, UInt64(maximumFrames), 4096, pointer,
        sourceCheckFLACPrepareSpectrum, sourceCheckFLACReceiveSpectrumSamples,
        sourceCheckFLACIsCancelled, &sampleRate, &channels, &frameLength
    )
    if context.isCancelled() || status == 1 { throw CancellationError() }
    if let error = context.error { throw error }
    guard status == 0, sampleRate > 0, sampleRate == context.sampleRate, (1...8).contains(channels), frameLength > 0,
          let spectrum = context.spectrum, let firstChannelSpectrum = context.firstChannelSpectrum,
          spectrum.columns.count == firstChannelSpectrum.columns.count else { throw SourceCheckMetadataError.invalidFile }
    var after = stat()
    guard fstat(descriptor, &after) == 0, before.st_size == after.st_size,
          before.st_mtimespec.tv_sec == after.st_mtimespec.tv_sec,
          before.st_mtimespec.tv_nsec == after.st_mtimespec.tv_nsec,
          before.st_ctimespec.tv_sec == after.st_ctimespec.tv_sec,
          before.st_ctimespec.tv_nsec == after.st_ctimespec.tv_nsec else { throw SourceCheckMetadataError.invalidFile }
    return SourceCheckSpectrumMeasurement(columns: firstChannelSpectrum.columns, sampleRate: Double(sampleRate), displayColumns: spectrum.columns)
}

@MainActor
final class SystemSourceCheckMediaFilePicker: SourceCheckMediaFilePicking {
    static func contentType(forExtension fileExtension: String) -> UTType? {
        SourceCheckSupportedMedia.contentType(forExtension: fileExtension)
    }

    static var allowedContentTypes: [UTType] {
        SourceCheckSupportedMedia.extensions.sorted().compactMap(contentType(forExtension:))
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
        } catch { throw SourceCheckMediaAuthorizationError.systemDiagnostic(error) }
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
    case duplicateFile(SourceCheckAuthorizedMediaSummary)
    case unauthorized
    case unavailable
    case systemFailure(domain: String, code: Int)

    static func systemDiagnostic(_ error: Error) -> Self {
        let underlying = error as NSError
        let allowedDomains = [NSCocoaErrorDomain, NSPOSIXErrorDomain, NSOSStatusErrorDomain, NSURLErrorDomain]
        let domain = allowedDomains.contains(underlying.domain) ? underlying.domain : "SystemError"
        return .systemFailure(domain: domain, code: underlying.code)
    }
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
    private let firstChannelOnly: Bool
    private var pending: [Float] = []
    private(set) var columns: [[Float]] = []

    init(fftSize: Int, hopSize: Int, maxColumns: Int, channels: Int, firstChannelOnly: Bool = false) throws {
        guard (64...4096).contains(fftSize), fftSize.nonzeroBitCount == 1,
              (1...fftSize).contains(hopSize), (1...4096).contains(maxColumns),
              (1...8).contains(channels), fftSize * maxColumns <= 4_194_304 else {
            throw SourceCheckMetadataError.unavailable
        }
        size = fftSize; hop = hopSize; limit = maxColumns; self.channels = channels; self.firstChannelOnly = firstChannelOnly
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
                if firstChannelOnly {
                    if channel == 0 { sample = value }
                } else {
                    sample += value / Float(channels)
                }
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
        // Display the windowed two-sided FFT magnitude, without coherent-gain
        // compensation or doubling the interior bins.
        return (0...(size / 2)).map { bin in
            Float(hypot(real[bin], imag[bin]) / Double(size))
        }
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
    private var pendingDuplicate: (identity: String, summary: SourceCheckAuthorizedMediaSummary)?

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
            let identity = Self.canonicalFileIdentity(url, extension: url.pathExtension)
            if let existing = storedAuthorizedMediaByIdentity()[identity] {
                pendingDuplicate = (identity, existing)
                throw SourceCheckMediaAuthorizationError.duplicateFile(existing)
            }
            pendingDuplicate = nil
            let record = StoredFile(id: UUID().uuidString.lowercased(), bookmark: try bookmarkAccess.createReadOnlyBookmark(for: url), name: url.deletingPathExtension().lastPathComponent)
            var records = loadStoredFiles()
            records.append(record)
            defaults.set(try PropertyListEncoder().encode(records), forKey: Self.fileStorageKey)
            return SourceCheckAuthorizedMediaSummary(id: record.id, name: record.name)
        } catch let error as SourceCheckMediaAuthorizationError { throw error }
        catch { throw SourceCheckMediaAuthorizationError.systemDiagnostic(error) }
    }

    func confirmReplacement(of existing: SourceCheckAuthorizedMediaSummary) throws -> SourceCheckAuthorizedMediaSummary {
        guard let pendingDuplicate,
              pendingDuplicate.summary == existing,
              storedAuthorizedMediaByIdentity()[pendingDuplicate.identity]?.id == existing.id else {
            throw SourceCheckMediaAuthorizationError.unavailable
        }
        self.pendingDuplicate = nil
        return existing
    }

    private func loadStoredFiles() -> [StoredFile] {
        guard let data = defaults.data(forKey: Self.fileStorageKey),
              let records = try? PropertyListDecoder().decode([StoredFile].self, from: data) else { return [] }
        return records
    }

    private func storedAuthorizedMediaByIdentity() -> [String: SourceCheckAuthorizedMediaSummary] {
        var mediaByIdentity: [String: SourceCheckAuthorizedMediaSummary] = [:]
        for record in loadStoredFiles() {
            guard let url = try? bookmarkAccess.resolveBookmark(record.bookmark), Self.isRegularFile(at: url) else { continue }
            mediaByIdentity[Self.canonicalFileIdentity(url, extension: url.pathExtension)] = SourceCheckAuthorizedMediaSummary(id: record.id, name: record.name)
        }
        for record in loadStoredMedia() {
            let name = record.relativePath
            guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.utf8.contains(0),
                  let folderURL = try? bookmarkAccess.resolveBookmark(record.folderBookmark) else { continue }
            let url = folderURL.appendingPathComponent(name, isDirectory: false)
            guard Self.isRegularFile(at: url) else { continue }
            let identity = Self.canonicalFileIdentity(url, extension: url.pathExtension)
            if mediaByIdentity[identity] == nil {
                mediaByIdentity[identity] = SourceCheckAuthorizedMediaSummary(id: record.id, name: record.name)
            }
        }
        return mediaByIdentity
    }

    private static func canonicalFileIdentity(_ url: URL) -> String {
        url.standardizedFileURL.resolvingSymlinksInPath().standardizedFileURL.path
    }

    private static func canonicalFileIdentity(_ url: URL, extension fileExtension: String) -> String {
        "\(canonicalFileIdentity(url))|\(fileExtension.lowercased())"
    }

    private static func isRegularFile(at url: URL) -> Bool {
        var info = stat()
        return lstat(url.path, &info) == 0 && info.st_mode & S_IFMT == S_IFREG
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
                    receive: @escaping ([Float]) throws -> Void) throws -> SourceCheckDecodedFormat {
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
            let context = SourceCheckFLACDecodeContext(
                chunkFrames: chunkFrames, maximumFrames: maximumFrames,
                isCancelled: isCancelled, receive: receive
            )
            let pointer = Unmanaged.passUnretained(context).toOpaque()
            var sampleRate: UInt32 = 0
            var channels: UInt32 = 0
            var totalFrames: UInt64 = 0
            let status = sourceCheckFLACDecodeDescriptor(
                descriptor, UInt64(maximumFrames), UInt32(chunkFrames), pointer,
                sourceCheckFLACPrepareDecodedSamples, sourceCheckFLACReceiveDecodedSamples,
                sourceCheckFLACIsDecodeCancelled, &sampleRate, &channels, &totalFrames
            )
            if isCancelled() || status == 1 { throw CancellationError() }
            if let error = context.error { throw error }
            guard status == 0, sampleRate == context.sampleRate, channels == context.channels,
                  totalFrames == context.totalFrames, totalFrames > 0 else {
                throw SourceCheckMetadataError.invalidFile
            }
            var after = stat()
            guard fstat(descriptor, &after) == 0, before.st_size == after.st_size,
                  before.st_mtimespec.tv_sec == after.st_mtimespec.tv_sec,
                  before.st_mtimespec.tv_nsec == after.st_mtimespec.tv_nsec,
                  before.st_ctimespec.tv_sec == after.st_ctimespec.tv_sec,
                  before.st_ctimespec.tv_nsec == after.st_ctimespec.tv_nsec else { throw SourceCheckMetadataError.invalidFile }
            return SourceCheckDecodedFormat(sampleRate: Double(sampleRate), channels: Int(channels))
        }
    }

    func analyzeFLAC(for id: String) async throws -> [[Float]] {
        try await analyzeFLACWithFormat(for: id).displayColumns
    }

    func analyzeFLACWithFormat(for id: String) async throws -> SourceCheckSpectrumMeasurement {
        try Task.checkCancellation()
        let (descriptor, url) = try openAuthorizedDescriptor(for: id)
        defer {
            close(descriptor)
            bookmarkAccess.endAccess(to: url)
        }
        let worker = Task.detached(priority: .userInitiated) {
            try sourceCheckAnalyzeFLACDescriptor(descriptor, maximumFrames: 100_000_000)
        }
        let columns = try await withTaskCancellationHandler {
            try await worker.value
        } onCancel: {
            worker.cancel()
        }
        try Task.checkCancellation()
        return columns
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
        var knownIdentities = Set(storedAuthorizedMediaByIdentity().keys)
        let summaries = candidates.compactMap { fileURL -> SourceCheckAuthorizedMediaSummary? in
            let identity = Self.canonicalFileIdentity(fileURL, extension: fileURL.pathExtension)
            guard knownIdentities.insert(identity).inserted else { return nil }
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
