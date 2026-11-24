import Foundation

enum AgentControlTestLaunchdBootstrap {
    enum Error: Swift.Error {
        case productionConfigurationNotAllowed
        case launchctlFailed(String)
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
        domain: String = "gui/\(getuid())"
    ) throws -> URL {
        guard configuration.testRunIdentifier != nil else { throw Error.productionConfigurationNotAllowed }
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AgentControl-\(configuration.testRunIdentifier!)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let plistURL = directory.appendingPathComponent("\(configuration.launchdLabel).plist")
        let data = try PropertyListSerialization.data(
            fromPropertyList: propertyList(configuration: configuration, executableURL: executableURL),
            format: .xml,
            options: 0
        )
        try data.write(to: plistURL, options: .atomic)
        try runLaunchctl(launchctlURL, arguments: ["bootstrap", domain, plistURL.path])
        return plistURL
    }

    static func unbootstrap(
        configuration: AgentControlLaunchConfiguration,
        plistURL: URL,
        launchctlURL: URL = URL(fileURLWithPath: "/bin/launchctl"),
        domain: String = "gui/\(getuid())"
    ) throws {
        guard configuration.testRunIdentifier != nil else { throw Error.productionConfigurationNotAllowed }
        try runLaunchctl(launchctlURL, arguments: ["bootout", domain, plistURL.path])
        try? FileManager.default.removeItem(at: plistURL.deletingLastPathComponent())
    }

    private static func runLaunchctl(_ executable: URL, arguments: [String]) throws {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw Error.launchctlFailed("launchctl exited with status \(process.terminationStatus)")
        }
    }
}
