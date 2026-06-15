import Foundation
import Combine

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var dashboard: DashboardStats?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let dashboardService = DashboardService()

    func loadDashboard() async {
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            dashboard = try await dashboardService.getStats()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
