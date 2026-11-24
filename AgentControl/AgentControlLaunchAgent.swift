import Foundation

final class AgentControlLaunchAgent: NSObject {
    let configuration: AgentControlLaunchConfiguration
    let commandRelay: AgentControlCommandRelay
    var registrationServiceName: String { configuration.registrationService }
    var commandServiceName: String { configuration.commandService }

    private var registrationListener: NSXPCListener?
    private var commandListener: NSXPCListener?
    private var registrationDelegate: RegistrationListenerDelegate?
    private var commandDelegate: AgentControlCommandListenerDelegate?

    init(configuration: AgentControlLaunchConfiguration = .production) {
        self.configuration = configuration
        self.commandRelay = AgentControlCommandRelay(configuration: configuration)
    }

    func run() {
        guard AFVerifiedPeerRequirementForSelfIdentifier(
            configuration.launchAgentIdentifier, configuration.companionIdentifier
        ) != nil else {
            exit(EXIT_FAILURE)
        }

        let registration = NSXPCListener(machServiceName: registrationServiceName)
        let commands = NSXPCListener(machServiceName: commandServiceName)
        registrationListener = registration
        commandListener = commands
        let registrationDelegate = RegistrationListenerDelegate(agent: self, configuration: configuration)
        let commandDelegate = AgentControlCommandListenerDelegate(relay: commandRelay, configuration: configuration)
        self.registrationDelegate = registrationDelegate
        self.commandDelegate = commandDelegate
        registration.delegate = registrationDelegate
        commands.delegate = commandDelegate
        registration.activate()
        commands.activate()
        dispatchMain()
    }

    fileprivate func acceptAppEndpoint(_ endpoint: NSXPCListenerEndpoint, connection: NSXPCConnection) {
        commandRelay.acceptAppEndpoint(endpoint, connection: connection)
    }

}
private final class RegistrationListenerDelegate: NSObject, NSXPCListenerDelegate {
    private let agent: AgentControlLaunchAgent
    private let configuration: AgentControlLaunchConfiguration

    init(agent: AgentControlLaunchAgent, configuration: AgentControlLaunchConfiguration) {
        self.agent = agent
        self.configuration = configuration
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        guard let requirement = AFVerifiedPeerRequirementForSelfIdentifier(
            configuration.launchAgentIdentifier, configuration.appIdentifier
        ) else {
            return false
        }
        connection.setCodeSigningRequirement(requirement)
        let interface = NSXPCInterface(with: AFLaunchAgentRegistrationProtocol.self)
        AFAllowListenerEndpointArgument(interface)
        connection.exportedInterface = interface
        connection.exportedObject = RegistrationExport(agent: agent, connection: connection)
        connection.resume()
        return true
    }
}

private final class RegistrationExport: NSObject, AFLaunchAgentRegistrationProtocol {
    private let agent: AgentControlLaunchAgent
    private weak var connection: NSXPCConnection?

    init(agent: AgentControlLaunchAgent, connection: NSXPCConnection) {
        self.agent = agent
        self.connection = connection
    }

    func registerAppEndpoint(_ endpoint: NSXPCListenerEndpoint, withReply reply: @escaping @Sendable () -> Void) {
        guard let connection else { reply(); return }
        agent.acceptAppEndpoint(endpoint, connection: connection)
        reply()
    }
}
