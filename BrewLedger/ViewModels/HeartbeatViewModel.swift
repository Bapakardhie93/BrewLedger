import Combine
import Foundation

@MainActor
final class HeartbeatViewModel: ObservableObject {
    func run(session: SessionManager) async {
        let supportedRoles = ["MANAGEMENT", "KASIR", "GUDANG"]
        guard supportedRoles.contains(session.normalizedRole) else { return }

        while !Task.isCancelled && session.isLoggedIn {
            do {
                try await HeartbeatService.shared.send()
            } catch APIError.unauthorized {
                session.logout()
                return
            } catch {
                // A temporary connection failure must not invalidate a valid session.
            }

            do {
                try await Task.sleep(for: .seconds(40))
            } catch {
                return
            }
        }
    }
}
