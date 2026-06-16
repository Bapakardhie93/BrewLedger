import Foundation

final class HeartbeatService {
    static let shared = HeartbeatService()

    func send() async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/users/heartbeat",
            method: "POST"
        )
    }
}
