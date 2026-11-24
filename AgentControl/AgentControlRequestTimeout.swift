import CoreFoundation
import Foundation

enum AgentControlRequestTimeout {
    static let ordinary: DispatchTimeInterval = .seconds(2)
    private static let folderAuthorization: DispatchTimeInterval = .seconds(120)

    static func interval(for request: Data) -> DispatchTimeInterval {
        guard request.count <= 4_096,
              let json = try? JSONSerialization.jsonObject(with: request),
              let payload = json as? [String: Any],
              Set(payload.keys) == ["version", "command"],
              let version = payload["version"] as? NSNumber,
              CFGetTypeID(version) != CFBooleanGetTypeID(),
              version.doubleValue.isFinite,
              version.doubleValue.rounded(.towardZero) == version.doubleValue,
              version.doubleValue == 1,
              payload["command"] as? String == "media.authorize_folder" else {
            return ordinary
        }
        return folderAuthorization
    }
}
