import Foundation

enum AgentControlTestLaunchdBootstrap {
    enum Error: LocalizedError {
        case productionConfigurationNotAllowed
        case cleanupRefused(String)
        case cleanupFailed(operation: String, cleanup: String)
        case launchctlFailed(command: String, status: Int32, output: String)
        case launchctlCouldNotStart(command: String, reason: String)

        var errorDescription: String? {
            switch self {
            case .productionConfigurationNotAllowed:
                return "refusing to bootstrap the production Agent Control configuration"
            case let .cleanupRefused(reason):
                return "refusing unsafe launchd test cleanup: \(reason)"
            case let .cleanupFailed(operation, cleanup):
                return "\(operation); cleanup also failed: \(cleanup)"
            case let .launchctlFailed(command, status, output):
                let details = output.isEmpty ? "" : "\n\(output.trimmingCharacters(in: .whitespacesAndNewlines))"
                return "\(command) exited with status \(status)\(details)"
            case let .launchctlCouldNotStart(command, reason):
                return "could not start \(command): \(reason)"
            }
        }
    }

    static func propertyList(
        configuration: AgentControlLaunchConfiguration,
        executableURL: URL
    ) -> [String: Any] {
        precondition(configuration.testRunIdentifier != nil, "test bootstrap requires an isolated test-run configuration")
        return [
            "Label": configuration.launchdLabel,
            "ProgramArguments": [executableURL.path, "--test-run", configuration.testRunIdentifier!],
            "MachServices": [
                configuration.registrationService: true,
                configuration.commandService: true
            ]
        ]
    }

    static func bootstrap(
        configuration: AgentControlLaunchConfiguration,
        executableURL: URL,
        launchctlURL: URL = URL(fileURLWithPath: "/bin/launchctl"),
        domain: String = "gui/\(getuid())",
        retainHandle: (URL) -> Void = { _ in }
    ) throws -> URL {
        guard let identifier = configuration.testRunIdentifier else {
            throw Error.productionConfigurationNotAllowed
        }
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AgentControl-\(identifier)-\(UUID().uuidString.lowercased())", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        let ownerURL = directory.appendingPathComponent(".agent-control-test-owner")
        let plistURL = directory.appendingPathComponent("\(configuration.launchdLabel).plist")
        var bootstrapAttempted = false
        do {
            try Data(identifier.utf8).write(to: ownerURL, options: .atomic)
            let data = try PropertyListSerialization.data(
                fromPropertyList: propertyList(configuration: configuration, executableURL: executableURL),
                format: .xml,
                options: 0
            )
            try data.write(to: plistURL, options: .atomic)
            retainHandle(plistURL)
            bootstrapAttempted = true
            try runLaunchctl(launchctlURL, arguments: ["bootstrap", domain, plistURL.path])
        } catch {
            var cleanupError: Swift.Error?
            if FileManager.default.fileExists(atPath: ownerURL.path) {
                do {
                    if bootstrapAttempted {
                        try unbootstrap(configuration: configuration, plistURL: plistURL,
                                        launchctlURL: launchctlURL, domain: domain)
                    } else {
                        try removeOwnedFiles(configuration: configuration, plistURL: plistURL, ownerURL: ownerURL)
                    }
                } catch {
                    cleanupError = error
                }
            } else if (try? FileManager.default.contentsOfDirectory(atPath: directory.path).isEmpty) == true {
                do {
                    try FileManager.default.removeItem(at: directory)
                } catch {
                    cleanupError = error
                }
            }
            if let cleanupError {
                throw Error.cleanupFailed(operation: error.localizedDescription,
                                          cleanup: cleanupError.localizedDescription)
            }
            throw error
        }
        return plistURL
    }

    static func unbootstrap(
        configuration: AgentControlLaunchConfiguration,
        plistURL: URL,
        launchctlURL: URL = URL(fileURLWithPath: "/bin/launchctl"),
        domain: String = "gui/\(getuid())"
    ) throws {
        guard configuration.testRunIdentifier != nil else {
            throw Error.productionConfigurationNotAllowed
        }
        let ownerURL = try ownedPaths(configuration: configuration, plistURL: plistURL)
        guard FileManager.default.fileExists(atPath: ownerURL.path) else { return }
        try validateOwnedContents(configuration: configuration, plistURL: plistURL, ownerURL: ownerURL)
        let arguments = FileManager.default.fileExists(atPath: plistURL.path)
            ? ["bootout", domain, plistURL.path]
            : ["bootout", "\(domain)/\(configuration.launchdLabel)"]
        do {
            try runLaunchctl(launchctlURL, arguments: arguments)
        } catch {
            let firstBootoutError = error
            do {
                try runLaunchctl(launchctlURL, arguments: arguments)
            } catch {
                throw Error.cleanupFailed(operation: firstBootoutError.localizedDescription,
                                          cleanup: error.localizedDescription)
            }
            try removeOwnedFiles(configuration: configuration, plistURL: plistURL, ownerURL: ownerURL)
            throw firstBootoutError
        }
        try removeOwnedFiles(configuration: configuration, plistURL: plistURL, ownerURL: ownerURL)
    }

    private static func ownedPaths(configuration: AgentControlLaunchConfiguration, plistURL: URL) throws -> URL {
        guard let identifier = configuration.testRunIdentifier else {
            throw Error.productionConfigurationNotAllowed
        }
        let directory = plistURL.deletingLastPathComponent().standardizedFileURL
        let temporaryDirectory = FileManager.default.temporaryDirectory.standardizedFileURL
        let directoryName = directory.lastPathComponent
        let prefix = "AgentControl-\(identifier)-"
        let directoryValues = try? directory.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
        let directoryExists = FileManager.default.fileExists(atPath: directory.path)
        guard directory.deletingLastPathComponent().path == temporaryDirectory.path,
              directoryName.hasPrefix(prefix),
              UUID(uuidString: String(directoryName.dropFirst(prefix.count))) != nil,
              (!directoryExists || (directoryValues?.isDirectory == true && directoryValues?.isSymbolicLink != true)),
              plistURL.lastPathComponent == "\(configuration.launchdLabel).plist" else {
            throw Error.cleanupRefused("property list is outside this invocation's unique temporary directory")
        }
        return directory.appendingPathComponent(".agent-control-test-owner")
    }

    private static func validateOwnedContents(
        configuration: AgentControlLaunchConfiguration,
        plistURL: URL,
        ownerURL: URL
    ) throws {
        guard let identifier = configuration.testRunIdentifier else {
            throw Error.productionConfigurationNotAllowed
        }
        let directory = plistURL.deletingLastPathComponent()
        guard try fileExistsAsRegularFile(ownerURL),
              let owner = try? String(contentsOf: ownerURL, encoding: .utf8),
              owner == identifier else {
            throw Error.cleanupRefused("ownership marker does not match this run")
        }
        let contents = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        let allowedNames = Set([ownerURL.lastPathComponent, plistURL.lastPathComponent])
        guard Set(contents).isSubset(of: allowedNames) else {
            throw Error.cleanupRefused("temporary directory contains files not owned by this run")
        }
        if FileManager.default.fileExists(atPath: plistURL.path) {
            guard try fileExistsAsRegularFile(plistURL),
                  let data = try? Data(contentsOf: plistURL),
                  let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
                  plist["Label"] as? String == configuration.launchdLabel,
                  (plist["ProgramArguments"] as? [String])?.contains("--test-run") == true,
                  (plist["ProgramArguments"] as? [String])?.contains(identifier) == true else {
                throw Error.cleanupRefused("property list does not belong to this run")
            }
        }
    }

    private static func removeOwnedFiles(
        configuration: AgentControlLaunchConfiguration,
        plistURL: URL,
        ownerURL: URL
    ) throws {
        let directory = plistURL.deletingLastPathComponent()
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        try validateOwnedContents(configuration: configuration, plistURL: plistURL, ownerURL: ownerURL)
        if FileManager.default.fileExists(atPath: plistURL.path) {
            try FileManager.default.removeItem(at: plistURL)
        }
        if FileManager.default.fileExists(atPath: ownerURL.path) {
            try FileManager.default.removeItem(at: ownerURL)
        }
        try FileManager.default.removeItem(at: directory)
    }

    private static func fileExistsAsRegularFile(_ url: URL) throws -> Bool {
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        return values.isRegularFile == true && values.isSymbolicLink != true
    }

    static func launchctlDomainOutput(
        domain: String,
        launchctlURL: URL = URL(fileURLWithPath: "/bin/launchctl")
    ) throws -> String {
        try runLaunchctl(launchctlURL, arguments: ["print", domain])
    }

    @discardableResult
    private static func runLaunchctl(_ executable: URL, arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = outputPipe
        let command = ([executable.path] + arguments).joined(separator: " ")
        do {
            try process.run()
        } catch {
            throw Error.launchctlCouldNotStart(command: command, reason: error.localizedDescription)
        }
        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let output = String(decoding: outputData, as: UTF8.self)
        guard process.terminationStatus == 0 else {
            throw Error.launchctlFailed(command: command, status: process.terminationStatus, output: output)
        }
        return output
    }
}
