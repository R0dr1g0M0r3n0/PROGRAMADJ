import Foundation
import Security

struct AgentControlStatusRoundTripFailure: Error, LocalizedError {
    let requestError: Error
    let cleanupError: Error

    var errorDescription: String? {
        "status request failed: \(requestError.localizedDescription); launchd cleanup failed: \(cleanupError.localizedDescription)"
    }
}

enum AgentControlStatusRoundTrip {
    static func run(launchAgentExecutableURL: URL, endpointExecutableURL: URL) throws {
        let identifier = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        let configuration = AgentControlLaunchConfiguration.testRun(identifier: identifier)
        let launchdDomain = "gui/\(getuid())"
        let plistURL = try AgentControlTestLaunchdBootstrap.bootstrap(
            configuration: configuration,
            executableURL: launchAgentExecutableURL,
            domain: launchdDomain
        )

        let endpointProcess = Process()
        endpointProcess.executableURL = endpointExecutableURL
        endpointProcess.arguments = ["--test-run", identifier]
        let outputPipe = Pipe()
        endpointProcess.standardOutput = outputPipe
        endpointProcess.standardError = FileHandle.standardError

        do {
            try endpointProcess.run()
            try waitForRegistrationAcknowledgement(from: outputPipe, process: endpointProcess)
            try submitSingleStatusRequest(configuration: configuration)
            endpointProcess.terminate()
            endpointProcess.waitUntilExit()
            try AgentControlTestLaunchdBootstrap.unbootstrap(
                configuration: configuration,
                plistURL: plistURL,
                domain: launchdDomain
            )
        } catch let requestError {
            if endpointProcess.isRunning {
                endpointProcess.terminate()
                endpointProcess.waitUntilExit()
            }
            do {
                try AgentControlTestLaunchdBootstrap.unbootstrap(
                    configuration: configuration,
                    plistURL: plistURL,
                    domain: launchdDomain
                )
            } catch let cleanupError {
                throw AgentControlStatusRoundTripFailure(
                    requestError: requestError,
                    cleanupError: cleanupError
                )
            }
            throw requestError
        }
        print("AgentControlStatusRoundTrip: one real XPC app.get_status request completed")
    }

    private static func waitForRegistrationAcknowledgement(from pipe: Pipe, process: Process) throws {
        let lock = NSLock()
        let ready = DispatchSemaphore(value: 0)
        var received = Data()
        pipe.fileHandleForReading.readabilityHandler = { handle in
            let bytes = handle.availableData
            guard !bytes.isEmpty else { return }
            lock.lock()
            received.append(bytes)
            let acknowledged = received.range(of: Data("REGISTERED\n".utf8)) != nil
            lock.unlock()
            if acknowledged { ready.signal() }
        }
        let result = ready.wait(timeout: .now() + .seconds(10))
        pipe.fileHandleForReading.readabilityHandler = nil
        guard result == .success else {
            let exit = process.isRunning ? "still running" : "exited with status \(process.terminationStatus)"
            throw NSError(
                domain: "AgentControlStatusRoundTrip",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey:
                    "timed out waiting for the app endpoint's XPC registration acknowledgement; endpoint process \(exit)"]
            )
        }
    }

    private static func submitSingleStatusRequest(configuration: AgentControlLaunchConfiguration) throws {
        guard let requirement = AFVerifiedPeerRequirementForSelfIdentifier(
            configuration.companionIdentifier, configuration.launchAgentIdentifier
        ) else {
            throw NSError(
                domain: "AgentControlStatusRoundTrip",
                code: 3,
                userInfo: [NSLocalizedDescriptionKey:
                    "XPC caller signing identity does not satisfy \(configuration.companionIdentifier)"]
            )
        }

        let connection = NSXPCConnection(machServiceName: configuration.commandService, options: [])
        connection.setCodeSigningRequirement(requirement)
        connection.remoteObjectInterface = NSXPCInterface(with: AFLaunchAgentCommandProtocol.self)
        connection.resume()
        defer { connection.invalidate() }

        let request = Data(#"{"version":1,"command":"app.get_status"}"#.utf8)
        let replyReady = DispatchSemaphore(value: 0)
        var response: Data?
        let proxy = connection.remoteObjectProxyWithErrorHandler { error in
            fputs("status command XPC error: \(error.localizedDescription)\n", stderr)
            replyReady.signal()
        } as? AFLaunchAgentCommandProtocol
        guard let proxy else {
            throw NSError(
                domain: "AgentControlStatusRoundTrip",
                code: 4,
                userInfo: [NSLocalizedDescriptionKey: "could not create the status command XPC proxy"]
            )
        }
        proxy.submitCommand(request) { reply in
            response = reply
            replyReady.signal()
        }
        guard replyReady.wait(timeout: .now() + .seconds(5)) == .success,
              let response else {
            throw NSError(
                domain: "AgentControlStatusRoundTrip",
                code: 5,
                userInfo: [NSLocalizedDescriptionKey:
                    "the single app.get_status XPC request did not receive a response within five seconds"]
            )
        }
        try validateStatusResponse(response)
    }

    private static func validateStatusResponse(_ response: Data) throws {
        guard let envelope = try JSONSerialization.jsonObject(with: response) as? [String: Any],
              Set(envelope.keys) == ["version", "status", "snapshot"],
              let version = envelope["version"] as? NSNumber,
              CFGetTypeID(version) != CFBooleanGetTypeID(), version.intValue == 1,
              envelope["status"] as? String == "completed",
              let snapshot = envelope["snapshot"] as? [String: Any],
              let sourceCheck = snapshot["sourceCheck"],
              JSONSerialization.isValidJSONObject(sourceCheck),
              let sourceCheckData = try? JSONSerialization.data(withJSONObject: sourceCheck),
              let decoded = try? SourceCheckStateSnapshot.decode(from: sourceCheckData) else {
            throw NSError(
                domain: "AgentControlStatusRoundTrip",
                code: 6,
                userInfo: [NSLocalizedDescriptionKey: "XPC response was not a valid completed v1 status envelope"]
            )
        }
        let expected = try SourceCheckStateStore().makeSnapshot()
        guard decoded == expected else {
            throw NSError(
                domain: "AgentControlStatusRoundTrip",
                code: 7,
                userInfo: [NSLocalizedDescriptionKey:
                    "XPC status response contained a Source Check snapshot different from the fixture state"]
            )
        }
    }
}
