import Foundation

class ActivityLogService {
    static let shared = ActivityLogService()

    func getActivityLogs() async throws -> [ActivityLog] {
        let response: ActivityLogListResponse = try await NetworkClient.shared.request(
            endpoint: "/api/activity-logs",
            method: "GET",
            requiresAuth: true
        )
        return response.logs
    }
}
