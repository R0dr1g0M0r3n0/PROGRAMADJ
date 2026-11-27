import Foundation
import Security

@main
enum AgentControlLaunchConfigurationTests {
    private static var expectationFailures: [String] = []

    static func main() {
        guard CommandLine.arguments.count == 3 else {
            fail("expected the built AgentControlLaunchAgent and status endpoint fixture paths from CTest")
        }
        let launchAgentExecutableURL = URL(fileURLWithPath: CommandLine.arguments[1])
        let statusEndpointExecutableURL = URL(fileURLWithPath: CommandLine.arguments[2])
        let combinedFailure = AgentControlStatusRoundTripFailure(
            requestError: NSError(domain: "RequestFailure", code: 1,
                                  userInfo: [NSLocalizedDescriptionKey: "status request failed"]),
            cleanupError: NSError(domain: "CleanupFailure", code: 2,
                                  userInfo: [NSLocalizedDescriptionKey: "launchd cleanup failed"])
        )
        expect(combinedFailure.localizedDescription.contains("status request failed"),
               "combined round-trip failure must preserve the original request error")
        expect(combinedFailure.localizedDescription.contains("launchd cleanup failed"),
               "combined round-trip failure must preserve the cleanup error")
        let production = AgentControlLaunchConfiguration.production
        var fixtureCode: SecStaticCode?
        let fixtureCodeStatus = SecStaticCodeCreateWithPath(statusEndpointExecutableURL as CFURL, [], &fixtureCode)
        guard fixtureCodeStatus == errSecSuccess, let fixtureCode else {
            fail("could not inspect signed status endpoint fixture: \(fixtureCodeStatus)")
        }
        var signingInformation: CFDictionary?
        let signingStatus = SecCodeCopySigningInformation(fixtureCode, SecCSFlags(rawValue: kSecCSSigningInformation), &signingInformation)
        guard signingStatus == errSecSuccess,
              let identifier = (signingInformation as? [String: Any])?[kSecCodeInfoIdentifier as String] as? String else {
            fail("could not read signed status endpoint fixture identifier: \(signingStatus)")
        }
        guard identifier == production.appIdentifier else {
            fail("signed status endpoint fixture identifier \(identifier) does not match app identifier \(production.appIdentifier)")
        }
        expect(production.registrationService == "com.audioforge.studio.agent-control.registration",
               "production registration Mach name must remain unchanged")
        expect(production.commandService == "com.audioforge.studio.agent-control.commands",
               "production command Mach name must remain unchanged")

        let testRunIdentifier = UUID().uuidString.lowercased()
        let isolated = AgentControlLaunchConfiguration.testRun(identifier: testRunIdentifier)
        let secondRun = AgentControlLaunchConfiguration.testRun(identifier: UUID().uuidString.lowercased())
        expect(isolated.registrationService == "com.audioforge.studio.agent-control.registration.\(testRunIdentifier)",
               "test registration Mach name must be isolated per run")
        expect(isolated.commandService == "com.audioforge.studio.agent-control.commands.\(testRunIdentifier)",
               "test command Mach name must be isolated per run")
        expect(isolated.launchdLabel != secondRun.launchdLabel,
               "each bootstrap invocation must use a unique launchd label")
        expect(isolated.launchAgentIdentifier == production.launchAgentIdentifier,
               "test config must retain the production LaunchAgent signing identity")
        expect(isolated.appIdentifier == production.appIdentifier,
               "test config must retain the production app signing identity")
        expect(isolated.companionIdentifier == production.companionIdentifier,
               "test config must retain the production companion signing identity")
        expect(AgentControlLaunchConfiguration.fromLaunchArguments([]) == production,
               "an ordinary launch must retain the production configuration")
        expect(AgentControlLaunchConfiguration.fromLaunchArguments(["--test-run", testRunIdentifier]) == isolated,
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
            "/tmp/AgentControlLaunchAgent", "--test-run", testRunIdentifier
        ], "test launchd job must start the test-only configuration path")

        let registrationInterface = AgentControlStatusRegistration.makeRegistrationRemoteInterface()
        let registrationSelector = NSSelectorFromString("registerAppEndpoint:withReply:")
        let allowedEndpointClasses = registrationInterface.classes(
            for: registrationSelector, argumentIndex: 0, ofReply: false
        )
        expect(allowedEndpointClasses.contains { String(describing: $0.base) == "NSXPCListenerEndpoint" },
               "the app registration client must allow NSXPCListenerEndpoint for its endpoint argument")

        let launchctlDomain = "gui/\(getuid())"
        let launchdFailures = realLaunchdBootstrapFailures(
            firstConfiguration: isolated,
            secondConfiguration: secondRun,
            executableURL: launchAgentExecutableURL,
            domain: launchctlDomain
        )
        if !launchdFailures.isEmpty {
            fail("real launchd bootstrap/cleanup failed:\n- " + launchdFailures.joined(separator: "\n- "))
        }
        do {
            try AgentControlStatusRoundTrip.run(
                launchAgentExecutableURL: launchAgentExecutableURL,
                endpointExecutableURL: statusEndpointExecutableURL
            )
        } catch {
            fail("real status XPC round-trip failed: \(error.localizedDescription)")
        }
        let launchdFailurePathFailures = testLaunchdFailurePaths(
            firstConfiguration: isolated,
            secondConfiguration: secondRun,
            executableURL: launchAgentExecutableURL,
            domain: launchctlDomain
        )
        if !launchdFailurePathFailures.isEmpty {
            fail("launchd failure-path checks failed:\n- " + launchdFailurePathFailures.joined(separator: "\n- "))
        }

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
        if !expectationFailures.isEmpty {
            fail("configuration and in-process checks failed:\n- " + expectationFailures.joined(separator: "\n- "))
        }
        print("AgentControlLaunchConfigurationTests: configuration and in-process checks passed; real launchd bootstrap and cleanup passed")
    }

    private static func fail(_ message: String) -> Never {
        fputs("FAIL: \(message)\n", stderr)
        exit(EXIT_FAILURE)
    }

    private static func realLaunchdBootstrapFailures(
        firstConfiguration: AgentControlLaunchConfiguration,
        secondConfiguration: AgentControlLaunchConfiguration,
        executableURL: URL,
        domain: String
    ) -> [String] {
        var failures: [String] = []
        var bootstrapped: [(AgentControlLaunchConfiguration, URL)] = []
        var sentinels: [(URL, String)] = []
        func removeSentinels() {
            for (url, contents) in sentinels {
                guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
                      values.isRegularFile == true,
                      values.isSymbolicLink != true,
                      (try? String(contentsOf: url, encoding: .utf8)) == contents else { continue }
                do {
                    try FileManager.default.removeItem(at: url)
                } catch {
                    failures.append("could not remove test-owned sentinel \(url.path): \(error)")
                }
            }
        }

        do {
            let firstURL = try AgentControlTestLaunchdBootstrap.bootstrap(
                configuration: firstConfiguration,
                executableURL: executableURL,
                domain: domain
            )
            bootstrapped.append((firstConfiguration, firstURL))
            let sentinelURL = firstURL.deletingLastPathComponent()
                .appendingPathComponent("another-run-owned-file")
            let sentinelContents = UUID().uuidString
            try Data(sentinelContents.utf8).write(to: sentinelURL)
            sentinels.append((sentinelURL, sentinelContents))

            let plistWasWritten = FileManager.default.fileExists(atPath: firstURL.path)
            var retainedSecondHandle: URL?
            let secondURL = try AgentControlTestLaunchdBootstrap.bootstrap(
                configuration: secondConfiguration,
                executableURL: executableURL,
                domain: domain,
                retainHandle: {
                    retainedSecondHandle = $0
                    bootstrapped.append((secondConfiguration, $0))
                }
            )
            record(retainedSecondHandle == secondURL,
                   "the second real bootstrap must retain its owned label before launchctl runs", into: &failures)
            record(firstURL.deletingLastPathComponent() != secondURL.deletingLastPathComponent(),
                   "each bootstrap invocation must own a unique temporary directory", into: &failures)

            try AgentControlTestLaunchdBootstrap.unbootstrap(
                configuration: secondConfiguration,
                plistURL: secondURL,
                domain: domain
            )

            var rejectedForeignFile = false
            do {
                try AgentControlTestLaunchdBootstrap.unbootstrap(
                    configuration: firstConfiguration,
                    plistURL: firstURL,
                    domain: domain
                )
            } catch {
                rejectedForeignFile = true
            }
            record(rejectedForeignFile,
                   "cleanup must refuse to boot out or delete a run when its directory contains foreign files",
                   into: &failures)
            record(FileManager.default.fileExists(atPath: sentinelURL.path),
                   "ownership rejection must preserve foreign files", into: &failures)

            let registeredJobs = try AgentControlTestLaunchdBootstrap.launchctlDomainOutput(domain: domain)
            record(registeredJobs.contains(firstConfiguration.launchdLabel),
                   "ownership rejection must leave this run's launchd job untouched", into: &failures)
            try FileManager.default.removeItem(at: sentinelURL)
            sentinels.removeAll { $0.0 == sentinelURL }

            try AgentControlTestLaunchdBootstrap.unbootstrap(
                configuration: firstConfiguration,
                plistURL: firstURL,
                domain: domain
            )
            try AgentControlTestLaunchdBootstrap.unbootstrap(
                configuration: firstConfiguration,
                plistURL: firstURL,
                domain: domain
            )
            let jobsAfterCleanup = try AgentControlTestLaunchdBootstrap.launchctlDomainOutput(domain: domain)
            record(plistWasWritten, "real launchd bootstrap must write the isolated job property list", into: &failures)
            record(registeredJobs.contains(firstConfiguration.launchdLabel),
                   "launchctl must report the isolated LaunchAgent after bootstrap", into: &failures)
            record(!jobsAfterCleanup.contains(firstConfiguration.launchdLabel),
                   "launchctl must no longer report the isolated LaunchAgent after cleanup", into: &failures)
            record(!FileManager.default.fileExists(atPath: firstURL.path),
                   "cleanup must remove the isolated job property list", into: &failures)
            record(!FileManager.default.fileExists(atPath: firstURL.deletingLastPathComponent().path),
                   "cleanup must remove the isolated temporary directory when it contains only owned files",
                   into: &failures)
        } catch {
            failures.append("real launchd bootstrap/cleanup operation failed: \(error)")
        }
        removeSentinels()
        failures.append(contentsOf: cleanupOwnedJobs(bootstrapped, domain: domain))
        return failures
    }

    private static func record(_ condition: Bool, _ message: String, into failures: inout [String]) {
        if !condition { failures.append(message) }
    }

    private static func testLaunchdFailurePaths(
        firstConfiguration: AgentControlLaunchConfiguration,
        secondConfiguration: AgentControlLaunchConfiguration,
        executableURL: URL,
        domain: String
    ) -> [String] {
        var failures: [String] = []
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AgentControlLaunchctlFailureTest-\(UUID().uuidString)", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
            let invocationLog = directory.appendingPathComponent("launchctl.log")
            let bootstrapCount = directory.appendingPathComponent("bootstrap-count")
            let bootoutCount = directory.appendingPathComponent("bootout-count")
            let launchctl = directory.appendingPathComponent("launchctl")
            let script = """
            #!/bin/sh
            printf '%s\\n' "$*" >> '\(invocationLog.path)'
            case "$1" in
              bootstrap)
                count=0; [ ! -f '\(bootstrapCount.path)' ] || count=$(cat '\(bootstrapCount.path)')
                count=$((count + 1)); echo "$count" > '\(bootstrapCount.path)'
                [ "$count" -ne 2 ] || exit 73
                exit 0
                ;;
              bootout)
                count=0; [ ! -f '\(bootoutCount.path)' ] || count=$(cat '\(bootoutCount.path)')
                count=$((count + 1)); echo "$count" > '\(bootoutCount.path)'
                [ "$count" -gt 4 ] || exit 74
                exit 0
                ;;
              *) exit 0 ;;
            esac
            """
            try script.write(to: launchctl, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: launchctl.path)

            var retainedHandles: [(AgentControlLaunchConfiguration, URL)] = []
            _ = try AgentControlTestLaunchdBootstrap.bootstrap(
                configuration: firstConfiguration,
                executableURL: executableURL,
                launchctlURL: launchctl,
                domain: domain,
                retainHandle: { retainedHandles.append((firstConfiguration, $0)) }
            )
            do {
                _ = try AgentControlTestLaunchdBootstrap.bootstrap(
                    configuration: secondConfiguration,
                    executableURL: executableURL,
                    launchctlURL: launchctl,
                    domain: domain,
                    retainHandle: { retainedHandles.append((secondConfiguration, $0)) }
                )
                failures.append("the injected second bootstrap failure unexpectedly succeeded")
            } catch {
                record(retainedHandles.count == 2,
                       "a failed second bootstrap must still expose its ownership-safe cleanup handle",
                       into: &failures)
                if let retainedSecondHandle = retainedHandles.last {
                    record(retainedSecondHandle.0.launchdLabel == secondConfiguration.launchdLabel,
                           "the retained failure handle must identify the second bootstrap's launchd label",
                           into: &failures)
                    record(FileManager.default.fileExists(atPath: retainedSecondHandle.1.path)
                           && FileManager.default.fileExists(
                               atPath: retainedSecondHandle.1.deletingLastPathComponent()
                                   .appendingPathComponent(".agent-control-test-owner").path
                           ),
                           "automatic cleanup failure must preserve the second job's recovery files",
                           into: &failures)
                }
            }

            let secondHandle = retainedHandles.last!
            let failedBootstrapCleanup = cleanupOwnedJobs(
                [(secondHandle.0, secondHandle.1)],
                launchctlURL: launchctl,
                domain: domain
            )
            record(!failedBootstrapCleanup.isEmpty,
                   "cleanup failure must be present in the returned failure list",
                   into: &failures)
            record(FileManager.default.fileExists(atPath: secondHandle.1.path),
                   "failed bootout must preserve the plist and ownership marker for retry",
                   into: &failures)
            let retryFailures = cleanupOwnedJobs(
                [(secondHandle.0, secondHandle.1)],
                launchctlURL: launchctl,
                domain: domain
            )
            record(retryFailures.isEmpty,
                   "cleanup retry must boot out and remove the failed-bootstrap job",
                   into: &failures)
            record(!FileManager.default.fileExists(atPath: secondHandle.1.deletingLastPathComponent().path),
                   "owned temporary files must be removed only after successful bootout",
                   into: &failures)

            let firstHandle = retainedHandles[0]
            let firstCleanupFailures = cleanupOwnedJobs([firstHandle], launchctlURL: launchctl, domain: domain)
            record(firstCleanupFailures.isEmpty,
                   "every previously owned label must still be booted out after a later bootstrap fails",
                   into: &failures)
            let missingPlistHandle = try AgentControlTestLaunchdBootstrap.bootstrap(
                configuration: firstConfiguration,
                executableURL: executableURL,
                launchctlURL: launchctl,
                domain: domain
            )
            try FileManager.default.removeItem(at: missingPlistHandle)
            try AgentControlTestLaunchdBootstrap.unbootstrap(
                configuration: firstConfiguration,
                plistURL: missingPlistHandle,
                launchctlURL: launchctl,
                domain: domain
            )
            let invocations = (try? String(contentsOf: invocationLog, encoding: .utf8)) ?? ""
            record(invocations.contains("bootout \(domain)/\(firstConfiguration.launchdLabel)"),
                   "a missing plist must still boot out the owned launchd label",
                   into: &failures)
        } catch {
            failures.append("launchd failure-path fixture failed: \(error)")
        }
        try? FileManager.default.removeItem(at: directory)
        return failures
    }

    private static func cleanupOwnedJobs(
        _ jobs: [(AgentControlLaunchConfiguration, URL)],
        launchctlURL: URL = URL(fileURLWithPath: "/bin/launchctl"),
        domain: String
    ) -> [String] {
        var failures: [String] = []
        for (configuration, plistURL) in jobs.reversed() {
            do {
                try AgentControlTestLaunchdBootstrap.unbootstrap(
                    configuration: configuration,
                    plistURL: plistURL,
                    launchctlURL: launchctlURL,
                    domain: domain
                )
            } catch {
                failures.append("deferred cleanup failed for \(configuration.launchdLabel): \(error)")
            }
        }
        return failures
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        if !condition() { expectationFailures.append(message) }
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
