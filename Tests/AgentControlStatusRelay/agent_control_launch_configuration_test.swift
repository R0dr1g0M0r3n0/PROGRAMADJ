import Foundation

@main
enum AgentControlLaunchConfigurationTests {
    static func main() {
        let production = AgentControlLaunchConfiguration.production
        expect(production.registrationService == "com.audioforge.studio.agent-control.registration",
               "production registration Mach name must remain unchanged")
        expect(production.commandService == "com.audioforge.studio.agent-control.commands",
               "production command Mach name must remain unchanged")

        let isolated = AgentControlLaunchConfiguration.testRun(identifier: "run-123")
        expect(isolated.registrationService == "com.audioforge.studio.agent-control.registration.run-123",
               "test registration Mach name must be isolated per run")
        expect(isolated.commandService == "com.audioforge.studio.agent-control.commands.run-123",
               "test command Mach name must be isolated per run")
        expect(isolated.launchAgentIdentifier == production.launchAgentIdentifier,
               "test config must retain the production LaunchAgent signing identity")
        expect(isolated.appIdentifier == production.appIdentifier,
               "test config must retain the production app signing identity")
        expect(isolated.companionIdentifier == production.companionIdentifier,
               "test config must retain the production companion signing identity")
        expect(AgentControlLaunchConfiguration.fromLaunchArguments([]) == production,
               "an ordinary launch must retain the production configuration")
        expect(AgentControlLaunchConfiguration.fromLaunchArguments(["--test-run", "run-123"]) == isolated,
               "the test launch argument must select the injected run configuration")
        expect(AgentControlLaunchConfiguration.fromLaunchArguments(["--test-run", "../prod"]) == nil,
               "test launch arguments must reject path-like run identifiers")

        let plist = AgentControlTestLaunchdBootstrap.propertyList(
            configuration: isolated,
            executableURL: URL(fileURLWithPath: "/tmp/AgentControlLaunchAgent")
        )
        let machServices = plist["MachServices"] as? [String: Bool]
        expect(plist["Label"] as? String == isolated.launchdLabel,
               "test launchd job must use its unique label")
        expect(machServices?[isolated.registrationService] == true,
               "test launchd plist must advertise the injected registration Mach name")
        expect(machServices?[isolated.commandService] == true,
               "test launchd plist must advertise the injected command Mach name")
        expect((plist["ProgramArguments"] as? [String]) == [
            "/tmp/AgentControlLaunchAgent", "--test-run", "run-123"
        ], "test launchd job must start the test-only configuration path")

        let registrationInterface = AgentControlStatusRegistration.makeRegistrationRemoteInterface()
        let registrationSelector = NSSelectorFromString("registerAppEndpoint:withReply:")
        let allowedEndpointClasses = registrationInterface.classes(
            for: registrationSelector, argumentIndex: 0, ofReply: false
        )
        expect(allowedEndpointClasses.contains { String(describing: $0.base) == "NSXPCListenerEndpoint" },
               "the app registration client must allow NSXPCListenerEndpoint for its endpoint argument")

        let launchctlStubDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AgentControlLaunchctlStub-\(UUID().uuidString)", isDirectory: true)
        try! FileManager.default.createDirectory(at: launchctlStubDirectory, withIntermediateDirectories: true)
        let launchctlStub = launchctlStubDirectory.appendingPathComponent("launchctl")
        let invocationLog = launchctlStubDirectory.appendingPathComponent("arguments.txt")
        try! "#!/bin/sh\nprintf '%s\\n' \"$@\" > '\(invocationLog.path)'\nexit 0\n"
            .write(to: launchctlStub, atomically: true, encoding: .utf8)
        try! FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: launchctlStub.path)
        let bootstrapURL = try! AgentControlTestLaunchdBootstrap.bootstrap(
            configuration: isolated,
            executableURL: URL(fileURLWithPath: "/tmp/AgentControlLaunchAgent"),
            launchctlURL: launchctlStub,
            domain: "gui/\(getuid())"
        )
        expect(FileManager.default.fileExists(atPath: bootstrapURL.path),
               "bootstrap helper must write the per-run launchd property list")
        let bootstrapArguments = (try? String(contentsOf: invocationLog, encoding: .utf8)) ?? ""
        expect(bootstrapArguments.contains("bootstrap") && bootstrapArguments.contains(bootstrapURL.path),
               "bootstrap helper must invoke launchctl bootstrap with the generated plist")
        try! AgentControlTestLaunchdBootstrap.unbootstrap(
            configuration: isolated,
            plistURL: bootstrapURL,
            launchctlURL: launchctlStub,
            domain: "gui/\(getuid())"
        )
        try? FileManager.default.removeItem(at: launchctlStubDirectory)

        var endpointReply: Data?
        var snapshotProviderInvocations = 0
        let dispatcher = AgentControlStatusDispatcher(sourceCheckSnapshotProvider: {
            snapshotProviderInvocations += 1
            return testSnapshot()
        })
        let endpoint = AgentControlStatusEndpoint(dispatcher: dispatcher)
        let statusRequest = Data(#"{"version":1,"command":"app.get_status"}"#.utf8)
        endpoint.submitCommand(statusRequest) {
            endpointReply = $0
        }
        expect(responseStatus(endpointReply) == "completed",
               "the app status endpoint must delegate a valid request to the dispatcher")
        expect(snapshotProviderInvocations == 1,
               "the app status endpoint must forward one status request to the shared dispatcher")
        expect(responseSnapshot(endpointReply)?["sourceCheck"] != nil,
               "the endpoint response must preserve the dispatched Source Check snapshot")

        for malformed in [Data(), Data("{".utf8), Data(#"{"version":true,"command":"app.get_status"}"#.utf8)] {
            var reply: Data?
            endpoint.submitCommand(malformed) { reply = $0 }
            expect(responseStatus(reply) == "invalid_argument",
                   "malformed requests must be rejected by the dispatcher")
        }

        expect(AgentControlRequestTimeout.interval(for: Data(#"{"version":1,"command":"app.get_status"}"#.utf8)) == .seconds(2),
               "status requests must retain the ordinary timeout boundary")
        expect(AgentControlRequestTimeout.interval(for: Data("{".utf8)) == .seconds(2),
               "malformed requests must retain the ordinary timeout boundary")
        let relay = AgentControlCommandRelay(configuration: isolated)
        var absentEndpointReply: Data?
        relay.submit(Data(#"{"version":1,"command":"app.get_status"}"#.utf8)) {
            absentEndpointReply = $0
        }
        expect(responseStatus(absentEndpointReply) == "unavailable",
               "an absent app endpoint must return unavailable without installing a fixture endpoint")

        let sharedStateOwner = SourceCheckStateOwner()
        let statusRegistration = AgentControlStatusRegistration(
            dispatcher: AgentControlStatusDispatcher(stateOwner: sharedStateOwner),
            configuration: isolated
        )
        withExtendedLifetime(statusRegistration) {}

        var registrationStarts = 0
        var registrationStops = 0
        var appRegistrationOwner: AgentControlStatusRegistrationOwner? = AgentControlStatusRegistrationOwner(
            registration: TestStatusRegistration(
                onStart: { registrationStarts += 1 },
                onStop: { registrationStops += 1 }
            )
        )
        weak var retainedRegistrationOwner = appRegistrationOwner
        var firstWindowRegistrationOwner: AgentControlStatusRegistrationOwner? = appRegistrationOwner
        var secondWindowRegistrationOwner: AgentControlStatusRegistrationOwner? = appRegistrationOwner
        expect(registrationStarts == 1, "the app-owned status registration must start once for multiple windows")
        firstWindowRegistrationOwner = nil
        expect(registrationStops == 0 && retainedRegistrationOwner != nil,
               "closing one window must not stop the app-wide status registration")
        secondWindowRegistrationOwner = nil
        expect(registrationStops == 0 && retainedRegistrationOwner != nil,
               "closing every window must not stop a registration retained by the app lifecycle")
        appRegistrationOwner = nil
        expect(registrationStops == 1 && retainedRegistrationOwner == nil,
               "the app lifecycle owner must stop registration exactly once when released")

        expect(AgentControlRequestTimeout.interval(for: statusRequest) == .seconds(2),
               "status requests must retain the ordinary timeout boundary")

        let productionAgent = AgentControlLaunchAgent()
        expect(productionAgent.configuration == production,
               "LaunchAgent construction must default to the production configuration")
        expect(productionAgent.registrationServiceName == production.registrationService,
               "production LaunchAgent construction must retain the registration Mach name")
        expect(productionAgent.commandServiceName == production.commandService,
               "production LaunchAgent construction must retain the command Mach name")
        expect(productionAgent.commandRelay.configuration == production,
               "production relay construction must receive the production configuration")

        let isolatedAgent = AgentControlLaunchAgent(configuration: isolated)
        expect(isolatedAgent.registrationServiceName == isolated.registrationService,
               "injected test configuration must reach registration listener construction")
        expect(isolatedAgent.commandServiceName == isolated.commandService,
               "injected test configuration must reach command listener construction")
        expect(isolatedAgent.commandRelay.configuration == isolated,
               "injected test configuration must reach relay construction")
        print("AgentControlLaunchConfigurationTests: configuration and in-process checks passed; launchctl invocation was stubbed")
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else {
            fputs("FAIL: \(message)\n", stderr)
            exit(EXIT_FAILURE)
        }
    }

    private static func testSnapshot() -> SourceCheckStateSnapshot {
        SourceCheckStateSnapshot(mode: .spek, selectedSyntheticFolder: .allMusic,
                                 searchQuery: "", authorizedMedia: [])
    }

    private static func responseStatus(_ response: Data?) -> String? {
        guard let response,
              let object = try? JSONSerialization.jsonObject(with: response) as? [String: Any] else { return nil }
        return object["status"] as? String
    }

    private static func responseSnapshot(_ response: Data?) -> [String: Any]? {
        guard let response,
              let object = try? JSONSerialization.jsonObject(with: response) as? [String: Any] else { return nil }
        return object["snapshot"] as? [String: Any]
    }
}

private final class TestStatusRegistration: AgentControlStatusRegistering {
    private let onStart: () -> Void
    private let onStop: () -> Void

    init(onStart: @escaping () -> Void, onStop: @escaping () -> Void) {
        self.onStart = onStart
        self.onStop = onStop
    }

    func start() { onStart() }
    func stop() { onStop() }
}
