import Foundation

/// The app-side XPC endpoint exposes only the existing status request.
/// Command validation and the response contract remain owned by the dispatcher.
final class AgentControlStatusEndpoint: NSObject, AFAppCommandEndpointProtocol {
    private let dispatcher: AgentControlStatusDispatcher

    init(dispatcher: AgentControlStatusDispatcher) {
        self.dispatcher = dispatcher
    }

    func submitCommand(_ request: Data, withReply reply: @escaping @Sendable (Data) -> Void) {
        reply(dispatcher.handle(request))
    }
}
