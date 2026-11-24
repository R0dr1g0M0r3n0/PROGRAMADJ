import Foundation

enum AgentControlWireResponse {
    static func data(status: String) -> Data {
        let object: [String: Any] = ["version": 1, "status": status]
        return (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])) ?? Data()
    }
}
