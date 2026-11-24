import Foundation

final class AgentControlCommandRelay {
    private let lock = NSLock()
    let configuration: AgentControlLaunchConfiguration
    private var appEndpoint: NSXPCListenerEndpoint?
    private var appRegistration: NSXPCConnection?

    init(configuration: AgentControlLaunchConfiguration = .production) {
        self.configuration = configuration
    }

    func acceptAppEndpoint(_ endpoint: NSXPCListenerEndpoint, connection: NSXPCConnection) {
        lock.lock()
        appEndpoint = endpoint
        appRegistration = connection
        lock.unlock()

        connection.invalidationHandler = { [weak self, weak connection] in
            guard let self else { return }
            self.lock.lock()
            if self.appRegistration === connection {
                self.appEndpoint = nil
                self.appRegistration = nil
            }
            self.lock.unlock()
        }
    }

    func installFixtureEndpoint(_ endpoint: NSXPCListenerEndpoint) {
        lock.lock()
        appEndpoint = endpoint
        appRegistration = nil
        lock.unlock()
    }

    func submit(_ request: Data, reply: @escaping (Data) -> Void) {
        guard request.count <= 4_096 else {
            reply(AgentControlWireResponse.data(status: "invalid_request"))
            return
        }

        lock.lock()
        let endpoint = appEndpoint
        lock.unlock()
        guard let endpoint,
              let requirement = AFVerifiedPeerRequirementForSelfIdentifier(
                configuration.launchAgentIdentifier, configuration.appIdentifier
              ) else {
            reply(AgentControlWireResponse.data(status: "unavailable"))
            return
        }

        let connection = NSXPCConnection(listenerEndpoint: endpoint)
        connection.setCodeSigningRequirement(requirement)
        connection.remoteObjectInterface = NSXPCInterface(with: AFAppCommandEndpointProtocol.self)
        connection.resume()

        let completion = OneShotDataReply(reply)
        let timeout = DispatchWorkItem {
            completion.finish(AgentControlWireResponse.data(status: "timed_out"))
            connection.invalidate()
        }
        DispatchQueue.global(qos: .userInitiated).asyncAfter(
            deadline: .now() + AgentControlRequestTimeout.interval(for: request), execute: timeout
        )
        connection.invalidationHandler = {
            completion.finish(AgentControlWireResponse.data(status: "unavailable"))
        }
        let proxy = connection.remoteObjectProxyWithErrorHandler { _ in
            completion.finish(AgentControlWireResponse.data(status: "unavailable"))
            connection.invalidate()
        } as? AFAppCommandEndpointProtocol
        guard let proxy else {
            completion.finish(AgentControlWireResponse.data(status: "unavailable"))
            connection.invalidate()
            return
        }
        proxy.submitCommand(request) { response in
            timeout.cancel()
            completion.finish(response)
            connection.invalidate()
        }
    }
}

final class AgentControlCommandListenerDelegate: NSObject, NSXPCListenerDelegate {
    private let relay: AgentControlCommandRelay
    private let configuration: AgentControlLaunchConfiguration

    init(relay: AgentControlCommandRelay,
         configuration: AgentControlLaunchConfiguration = .production) {
        self.relay = relay
        self.configuration = configuration
    }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        guard let requirement = AFVerifiedPeerRequirementForSelfIdentifier(
            configuration.launchAgentIdentifier, configuration.companionIdentifier
        ) else {
            return false
        }
        connection.setCodeSigningRequirement(requirement)
        connection.exportedInterface = NSXPCInterface(with: AFLaunchAgentCommandProtocol.self)
        connection.exportedObject = AgentControlCommandExport(relay: relay)
        connection.resume()
        return true
    }
}

private final class AgentControlCommandExport: NSObject, AFLaunchAgentCommandProtocol {
    private let relay: AgentControlCommandRelay

    init(relay: AgentControlCommandRelay) { self.relay = relay }

    func submitCommand(_ request: Data, withReply reply: @escaping @Sendable (Data) -> Void) {
        relay.submit(request) { reply($0) }
    }
}

private final class OneShotDataReply {
    private let lock = NSLock()
    private var completed = false
    private let reply: (Data) -> Void

    init(_ reply: @escaping (Data) -> Void) { self.reply = reply }

    func finish(_ response: Data) {
        lock.lock()
        guard !completed else { lock.unlock(); return }
        completed = true
        lock.unlock()
        reply(response)
    }
}
