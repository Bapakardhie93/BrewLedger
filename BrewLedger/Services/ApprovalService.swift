import Foundation

final class ApprovalService {
    static let shared = ApprovalService()

    func approvals() async throws -> [ApprovalRequest] {
        try await NetworkClient.shared.request(endpoint: "/api/approvals")
    }

    func approval(id: Int) async throws -> ApprovalRequest {
        try await NetworkClient.shared.request(endpoint: "/api/approvals/\(id)")
    }

    func approve(id: Int) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/approvals/\(id)/approve",
            method: "POST"
        )
    }

    func reject(id: Int, reason: String) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/approvals/\(id)/reject",
            method: "POST",
            body: try JSONEncoder().encode(RejectApprovalRequest(reason: reason))
        )
    }
}
