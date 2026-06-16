import Combine
import Foundation

extension Notification.Name {
    static let sessionExpired = Notification.Name("BrewLedger.sessionExpired")
    static let stockRequestsChanged = Notification.Name("BrewLedger.stockRequestsChanged")
    static let transactionsChanged = Notification.Name("BrewLedger.transactionsChanged")
}

@MainActor
final class SessionManager: ObservableObject {
    @Published private(set) var isLoggedIn = false
    @Published private(set) var role = ""

    var normalizedRole: String {
        role.replacingOccurrences(of: "ROLE_", with: "").uppercased()
    }

    private let tokenStore: TokenStoring
    private let defaults: UserDefaults
    private var cancellables = Set<AnyCancellable>()

    init(
        tokenStore: TokenStoring? = nil,
        defaults: UserDefaults = .standard
    ) {
        self.tokenStore = tokenStore ?? TokenManager.shared
        self.defaults = defaults

        migrateLegacyTokenIfNeeded()
        restoreSession()

        NotificationCenter.default.publisher(for: .sessionExpired)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.logout()
            }
            .store(in: &cancellables)
    }

    func login(token: String, role: String, username: String? = nil) throws {
        try tokenStore.saveToken(token)
        defaults.set(role, forKey: "user_role")

        if let username, !username.isEmpty {
            defaults.set(username, forKey: "username")
        }

        self.role = role
        isLoggedIn = true
    }

    func logout() {
        tokenStore.clearToken()
        defaults.removeObject(forKey: "jwt_token")
        defaults.removeObject(forKey: "user_role")

        role = ""
        isLoggedIn = false
    }

    private func restoreSession() {
        let savedToken = tokenStore.getToken() ?? ""
        let savedRole = defaults.string(forKey: "user_role") ?? ""

        role = savedRole
        isLoggedIn = !savedToken.isEmpty && !savedRole.isEmpty
    }

    private func migrateLegacyTokenIfNeeded() {
        guard tokenStore.getToken() == nil,
              let legacyToken = defaults.string(forKey: "jwt_token"),
              !legacyToken.isEmpty else {
            return
        }

        try? tokenStore.saveToken(legacyToken)
        defaults.removeObject(forKey: "jwt_token")
    }
}
