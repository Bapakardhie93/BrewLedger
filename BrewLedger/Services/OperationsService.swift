import Foundation

final class OperationsService {
    static let shared = OperationsService()

    func categories() async throws -> [CategoryResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/categories")
    }

    func createProduct(_ request: CreateProductRequest) async throws -> ProductResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/products",
            method: "POST",
            body: try JSONEncoder().encode(request)
        )
    }

    func updateProduct(id: Int, request: UpdateProductRequest) async throws -> ProductResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/products/\(id)",
            method: "PUT",
            body: try JSONEncoder().encode(request)
        )
    }

    func ingredients() async throws -> [IngredientResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/ingredients")
    }

    func createIngredient(_ request: CreateIngredientRequest) async throws -> IngredientResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/ingredients",
            method: "POST",
            body: try JSONEncoder().encode(request)
        )
    }

    func suppliers() async throws -> [SupplierResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/suppliers")
    }

    func createSupplier(_ request: CreateSupplierRequest) async throws -> SupplierResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/suppliers",
            method: "POST",
            body: try JSONEncoder().encode(request)
        )
    }

    func updateSupplier(id: Int, request: UpdateSupplierRequest) async throws -> SupplierResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/suppliers/\(id)",
            method: "PUT",
            body: try JSONEncoder().encode(request)
        )
    }

    func deleteSupplier(id: Int) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/suppliers/\(id)",
            method: "DELETE"
        )
    }

    func stockRequests() async throws -> [StockRequestResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/stock-requests")
    }

    func createStockRequest(_ request: CreateStockRequest) async throws -> StockRequestResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/stock-requests",
            method: "POST",
            body: try JSONEncoder().encode(request)
        )
    }

    func processStockRequest(id: Int) async throws -> StockRequestResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/stock-requests/\(id)/process",
            method: "PATCH"
        )
    }

    func completeStockRequest(id: Int) async throws -> StockRequestResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/stock-requests/\(id)/complete",
            method: "PATCH"
        )
    }

    func approvals() async throws -> [PurchaseOrderResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/approvals/purchase-orders")
    }

    func approvePurchaseOrder(id: Int) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/approvals/purchase-orders/\(id)/approve",
            method: "POST"
        )
    }

    func rejectPurchaseOrder(id: Int, reason: String) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/approvals/purchase-orders/\(id)/reject",
            method: "POST",
            body: try JSONEncoder().encode(ApprovalRejectRequest(reason: reason))
        )
    }

    func transactions() async throws -> [TransactionResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/transactions")
    }

    func transaction(id: Int) async throws -> TransactionResponse {
        try await NetworkClient.shared.request(endpoint: "/api/transactions/\(id)")
    }
}
