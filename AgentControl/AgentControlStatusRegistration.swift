import Foundation
import Combine

/// Publishes the status-only app endpoint to the LaunchAgent registration service.
/// The app must retain and start this object for the lifetime of its status surface.
protocol AgentControlStatusRegistering: AnyObject {
    func start()
    func stop()
}

final class AgentControlStatusRegistrationOwner: ObservableObject {
    private let registration: AgentControlStatusRegistering

    init(registration: AgentControlStatusRegistering) {
        self.registration = registration
        registration.start()
    }

    deinit {
        registration.stop()
    }
}

final class AgentControlStatusRegistration: NSObject, NSXPCListenerDelegate, AgentControlStatusRegistering {
    private let configuration: AgentControlLaunchConfiguration
    private let endpoint: AgentControlStatusEndpoint
    private let registrationAcknowledgement: @Sendable () -> Void
    private var listener: NSXPCListener?
    private var registration: NSXPCConnection?

    init(
        dispatcher: AgentControlStatusDispatcher,
        configuration: AgentControlLaunchConfiguration = .production,
        registrationAcknowledgement: @escaping @Sendable () -> Void = {}
    ) {
        self.configuration = configuration
        self.endpoint = AgentControlStatusEndpoint(dispatcher: dispatcher)
        self.registrationAcknowledgement = registrationAcknowledgement
    }

    static func makeRegistrationRemoteInterface() -> NSXPCInterface {
        let interface = NSXPCInterface(with: AFLaunchAgentRegistrationProtocol.self)
        AFAllowListenerEndpointArgument(interface)
        return interface
    }

    func start() {
        guard listener == nil else { return }
        let listener = NSXPCListener.anonymous()
        self.listener = listener
        listener.delegate = self
        listener.resume()

        guard let requirement = AFVerifiedPeerRequirementForSelfIdentifier(
            configuration.appIdentifier, configuration.launchAgentIdentifier
        ) else {
            listener.invalidate()
            self.listener = nil
            return
        }

        let connection = NSXPCConnection(machServiceName: configuration.registrationService, options: [])
        connection.setCodeSigningRequirement(requirement)
        connection.remoteObjectInterface = Self.makeRegistrationRemoteInterface()
        connection.invalidationHandler = { [weak self] in
            self?.registration = nil
        }
        connection.resume()
        registration = connection
        guard let proxy = connection.remoteObjectProxyWithErrorHandler({ _ in
            connection.invalidate()
        }) as? AFLaunchAgentRegistrationProtocol else {
            connection.invalidate()
            return
        }
        proxy.registerAppEndpoint(listener.endpoint) { [registrationAcknowledgement] in
            registrationAcknowledgement()
        }
    }

    func stop() {
        registration?.invalidate()
        registration = nil
        listener?.invalidate()
        listener = nil
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        guard let requirement = AFVerifiedPeerRequirementForSelfIdentifier(
            configuration.appIdentifier, configuration.launchAgentIdentifier
        ) else {
            return false
        }
        connection.setCodeSigningRequirement(requirement)
        connection.exportedInterface = NSXPCInterface(with: AFAppCommandEndpointProtocol.self)
        connection.exportedObject = endpoint
        connection.resume()
        return true
    }
}
