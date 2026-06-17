import Foundation

final class PosService {
    static let shared = PosService()

    func catalog(keyword: String = "") async throws -> PosCatalogResponse {
        let encodedKeyword = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return try await NetworkClient.shared.request(
            endpoint: "/api/pos/catalog?keyword=\(encodedKeyword)"
        )
    }

    func checkout(
        _ request: PosCheckoutRequest,
        idempotencyKey: String = "TX-\(UUID().uuidString)"
    ) async throws -> TransactionResponse {
        let body = try JSONEncoder().encode(request)
        let headers = ["Idempotency-Key": idempotencyKey]

        do {
            return try await NetworkClient.shared.request(
                endpoint: "/api/transactions",
                method: "POST",
                body: body,
                headers: headers
            )
        } catch APIError.serverError(let statusCode, _) where [403, 404, 405].contains(statusCode) {
            return try await NetworkClient.shared.request(
                endpoint: "/api/pos/checkout",
                method: "POST",
                body: body,
                headers: headers
            )
        }
    }

    func currentShift() async throws -> CashierShiftResponse? {
        try await NetworkClient.shared.requestOptional(endpoint: "/api/cashier-shifts/current")
    }

    func stockMovements() async throws -> [StockMovementResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/stock-movements")
    }
}
