import Foundation
import Combine

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var dashboard: DashboardStats?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var lastLoadedAt: Date?
    private let cacheLifetime: TimeInterval = 60

    private let dashboardService = DashboardService()

    func loadDashboard(forceRefresh: Bool = false) async {
        guard !isLoading else { return }

        if !forceRefresh,
           dashboard != nil,
           let lastLoadedAt,
           Date().timeIntervalSince(lastLoadedAt) < cacheLifetime {
            return
        }

        isLoading = true
        errorMessage = nil

        defer {
            isLoading = false
        }

        do {
            let latestDashboard = try await dashboardService.getStats()
            dashboard = latestDashboard
            lastLoadedAt = Date()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
