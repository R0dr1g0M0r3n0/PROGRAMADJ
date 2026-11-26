import Foundation
import Security

@main
enum AgentControlStatusEndpointFixture {
    static func main() {
        guard CommandLine.arguments.count == 3,
              CommandLine.arguments[1] == "--test-run",
              let configuration = AgentControlLaunchConfiguration.fromLaunchArguments(
                Array(CommandLine.arguments.dropFirst())
              ),
              AFVerifiedPeerRequirementForSelfIdentifier(
                configuration.appIdentifier, configuration.launchAgentIdentifier
              ) != nil else {
            fputs("status endpoint fixture has an invalid test-run argument or signing identity\n", stderr)
            exit(EXIT_FAILURE)
        }

        let stateOwner = SourceCheckStateOwner()
        let registration = AgentControlStatusRegistration(
            dispatcher: AgentControlStatusDispatcher(stateOwner: stateOwner),
            configuration: configuration,
            registrationAcknowledgement: {
                fputs("REGISTERED\n", stdout)
                fflush(stdout)
            }
        )
        registration.start()
        withExtendedLifetime((stateOwner, registration)) {
            dispatchMain()
        }
    }
}
