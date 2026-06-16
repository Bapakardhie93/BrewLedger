import Foundation
import Combine

@MainActor
final class ActiveUserViewModel: ObservableObject {
    @Published var currentUser: UserResponse?
    @Published var detailUser: UserResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?
    private var hasLoadedCurrentUser = false

    var isManagement: Bool { currentUser?.normalizedRole == "MANAGEMENT" }
    var isWarehouse: Bool { currentUser?.normalizedRole == "GUDANG" }

    func load(using user: UserResponse? = nil) async {
        if let user {
            currentUser = user
            hasLoadedCurrentUser = true
            return
        }

        guard !isLoading else { return }
        guard currentUser == nil || !hasLoadedCurrentUser else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            currentUser = try await AuthService.shared.currentUser()
            hasLoadedCurrentUser = true
        } catch APIError.unauthorized {
            errorMessage = "Sesi berakhir. Silakan login kembali."
            NotificationCenter.default.post(name: .sessionExpired, object: nil)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadDetail() async {
        guard let id = currentUser?.id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            detailUser = try await UserService.shared.getUserById(id: id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
