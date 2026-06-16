import Foundation
import Combine

@MainActor
final class ActivityLogViewModel: ObservableObject {
    @Published var activityLogs: [ActivityLog] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let logService = ActivityLogService.shared

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            activityLogs = try await logService.getActivityLogs()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
