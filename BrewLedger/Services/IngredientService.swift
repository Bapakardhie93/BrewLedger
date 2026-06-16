import Foundation

final class IngredientService {
    static let shared = IngredientService()

    func create(_ request: CreateIngredientRequest) async throws -> IngredientResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/ingredients",
            method: "POST",
            body: try JSONEncoder().encode(request)
        )
    }

    func submitNew(_ request: CreateIngredientRequest) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/ingredients/submit-new",
            method: "POST",
            body: try JSONEncoder().encode(request)
        )
    }

    func update(id: Int, request: CreateIngredientRequest) async throws -> IngredientResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/ingredients/\(id)",
            method: "PUT",
            body: try JSONEncoder().encode(request)
        )
    }
}
