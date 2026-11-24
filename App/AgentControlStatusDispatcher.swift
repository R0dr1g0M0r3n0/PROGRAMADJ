import Foundation

/// Pure in-process boundary for the existing Agent Control v1 status contract.
/// It deliberately knows nothing about playback, windows, media loading, or XPC.
struct AgentControlStatusDispatcher {
    static let protocolVersion = 1
    static let maximumRequestByteCount = 4_096
    static let maximumEncodedResponseByteCount = SourceCheckStateSnapshot.maximumEncodedByteCount

    private let sourceCheckSnapshotProvider: () throws -> SourceCheckStateSnapshot
    private let existingSnapshotProvider: () throws -> [String: Any]

    init(
        sourceCheckSnapshotProvider: @escaping () throws -> SourceCheckStateSnapshot,
        existingSnapshotProvider: @escaping () throws -> [String: Any] = { [:] }
    ) {
        self.sourceCheckSnapshotProvider = sourceCheckSnapshotProvider
        self.existingSnapshotProvider = existingSnapshotProvider
    }

    init(
        stateOwner: SourceCheckStateOwner,
        existingSnapshotProvider: @escaping () throws -> [String: Any] = { [:] }
    ) {
        self.sourceCheckSnapshotProvider = { try stateOwner.stateStore.makeSnapshot() }
        self.existingSnapshotProvider = existingSnapshotProvider
    }

    func handle(_ request: Data) -> Data {
        guard request.count <= Self.maximumRequestByteCount else {
            return response(status: "invalid_argument")
        }
        guard let object = try? JSONSerialization.jsonObject(with: request),
              let fields = object as? [String: Any] else {
            return response(status: "invalid_argument")
        }
        guard let version = fields["version"] as? NSNumber,
              CFGetTypeID(version) != CFBooleanGetTypeID(),
              version.doubleValue.isFinite else {
            return response(status: "invalid_argument")
        }
        guard version.doubleValue == Double(Self.protocolVersion) else {
            return response(status: "unsupported")
        }
        guard let command = fields["command"] as? String else {
            return response(status: "invalid_argument")
        }
        guard command == "app.get_status" else {
            return response(status: Set(fields.keys) == ["version", "command"] ? "unsupported" : "invalid_argument")
        }
        guard Set(fields.keys) == ["version", "command"] else {
            return response(status: "invalid_argument")
        }

        do {
            let sourceCheckSnapshot = try sourceCheckSnapshotProvider()
            guard SourceCheckStateSnapshot.isValid(sourceCheckSnapshot) else {
                return response(status: "unavailable")
            }
            let existingSnapshot = try existingSnapshotProvider()
            guard !containsForbiddenField(in: existingSnapshot) else {
                return response(status: "unavailable")
            }
            var snapshot = existingSnapshot
            let sourceCheckData = try JSONEncoder().encode(sourceCheckSnapshot)
            guard sourceCheckData.count <= Self.maximumEncodedResponseByteCount,
                  let sourceCheckObject = try JSONSerialization.jsonObject(with: sourceCheckData) as? [String: Any] else {
                return response(status: "unavailable")
            }
            guard !containsForbiddenField(in: sourceCheckObject) else {
                return response(status: "unavailable")
            }
            snapshot["sourceCheck"] = sourceCheckObject
            guard let response = try? JSONSerialization.data(withJSONObject: [
                "version": Self.protocolVersion,
                "status": "completed",
                "snapshot": snapshot
            ], options: [.sortedKeys]),
                  response.count <= Self.maximumEncodedResponseByteCount else {
                return response(status: "unavailable")
            }
            return response
        } catch {
            return response(status: "unavailable")
        }
    }

    private func response(status: String) -> Data {
        let value: [String: Any] = [
            "version": Self.protocolVersion,
            "status": status
        ]
        return (try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys])) ?? Data()
    }

    private func containsForbiddenField(in value: Any) -> Bool {
        if let object = value as? [String: Any] {
            return object.contains { key, nested in
                let normalizedKey = key.lowercased()
                return normalizedKey.contains("path")
                    || normalizedKey.contains("bookmark")
                    || containsForbiddenField(in: nested)
            }
        }
        if let values = value as? [Any] {
            return values.contains(where: containsForbiddenField)
        }
        return false
    }
}
