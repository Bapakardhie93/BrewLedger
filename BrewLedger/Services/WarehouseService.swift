import Foundation

final class WarehouseService {
    static let shared = WarehouseService()

    func warehouse() async throws -> WarehouseResponse {
        try await NetworkClient.shared.request(endpoint: "/api/warehouse")
    }
}
