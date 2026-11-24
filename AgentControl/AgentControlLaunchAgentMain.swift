import Foundation

@main
enum AgentControlLaunchAgentMain {
    static func main() {
        guard let configuration = AgentControlLaunchConfiguration.fromLaunchArguments(
            Array(CommandLine.arguments.dropFirst())
        ) else {
            exit(EXIT_FAILURE)
        }
        AgentControlLaunchAgent(configuration: configuration).run()
    }
}
