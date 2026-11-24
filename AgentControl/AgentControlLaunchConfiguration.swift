import Foundation

struct AgentControlLaunchConfiguration: Equatable {
    let registrationService: String
    let commandService: String
    let launchAgentIdentifier: String
    let launchdLabel: String
    let appIdentifier: String
    let companionIdentifier: String
    let testRunIdentifier: String?

    static let production = AgentControlLaunchConfiguration(
        registrationService: "com.audioforge.studio.agent-control.registration",
        commandService: "com.audioforge.studio.agent-control.commands",
        launchAgentIdentifier: "com.audioforge.studio.agent-control.launch-agent",
        launchdLabel: "com.audioforge.studio.agent-control.launch-agent",
        appIdentifier: "com.audioforge.studio",
        companionIdentifier: "com.audioforge.studio.agent-control-mcp",
        testRunIdentifier: nil
    )

    static func testRun(identifier: String) -> Self {
        precondition(isValidTestRunIdentifier(identifier), "test run identifier must be an alphanumeric launchd-safe token")
        let production = Self.production
        return Self(
            registrationService: "\(production.registrationService).\(identifier)",
            commandService: "\(production.commandService).\(identifier)",
            launchAgentIdentifier: production.launchAgentIdentifier,
            launchdLabel: "\(production.launchdLabel).test.\(identifier)",
            appIdentifier: production.appIdentifier,
            companionIdentifier: production.companionIdentifier,
            testRunIdentifier: identifier
        )
    }

    static func fromLaunchArguments(_ arguments: [String]) -> Self? {
        if arguments.isEmpty { return .production }
        guard arguments.count == 2, arguments[0] == "--test-run",
              isValidTestRunIdentifier(arguments[1]) else { return nil }
        return testRun(identifier: arguments[1])
    }

    private static func isValidTestRunIdentifier(_ identifier: String) -> Bool {
        !identifier.isEmpty && identifier.utf8.allSatisfy {
            ($0 >= 48 && $0 <= 57) || ($0 >= 65 && $0 <= 90) || ($0 >= 97 && $0 <= 122) || $0 == 45
        }
    }
}
