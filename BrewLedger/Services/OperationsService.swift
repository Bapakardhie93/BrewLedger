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

    func submitNewIngredient(_ request: CreateIngredientRequest) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/ingredients/submit-new",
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

    func submitWarehouseStockUpdate(
        _ request: WarehouseStockUpdateRequest
    ) async throws -> StockRequestResponse {
        try await createStockRequest(request.backendRequest)
    }

    func processStockRequest(id: Int) async throws -> StockRequestResponse {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/stock-requests/\(id)/process",
            method: "PATCH"
        )
        return try await refreshedStockRequest(id: id)
    }

    func completeStockRequest(id: Int) async throws -> StockRequestResponse {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/stock-requests/\(id)/complete",
            method: "PATCH"
        )
        return try await refreshedStockRequest(id: id)
    }

    func rejectStockRequest(id: Int, reason: String? = nil) async throws -> StockRequestResponse {
        let cleanReason = reason?.trimmingCharacters(in: .whitespacesAndNewlines)
        let body = cleanReason?.isEmpty == false
            ? try JSONEncoder().encode(ApprovalRejectRequest(reason: cleanReason!))
            : nil

        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/stock-requests/\(id)/reject",
            method: "PATCH",
            body: body
        )
        return try await refreshedStockRequest(id: id)
    }

    private func refreshedStockRequest(id: Int) async throws -> StockRequestResponse {
        guard let request = try await stockRequests().first(where: { $0.id == id }) else {
            throw APIError.serverError(
                statusCode: 404,
                message: "Pengajuan berhasil diperbarui, tetapi data terbaru belum ditemukan saat refresh."
            )
        }

        return request
    }

    func approvals() async throws -> [PurchaseOrderResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/purchase-orders")
    }

    func approvePurchaseOrder(id: Int) async throws {
        throw APIError.serverError(
            statusCode: 404,
            message: "Approval purchase order diproses melalui /api/approvals sesuai kontrak backend."
        )
    }

    func rejectPurchaseOrder(id: Int, reason: String) async throws {
        throw APIError.serverError(
            statusCode: 404,
            message: "Approval purchase order diproses melalui /api/approvals sesuai kontrak backend."
        )
    }

    func transactions() async throws -> [TransactionResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/transactions")
    }

    func transaction(id: Int) async throws -> TransactionResponse {
        try await NetworkClient.shared.request(endpoint: "/api/transactions/\(id)")
    }

    func voidTransaction(id: Int) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/transactions/\(id)/void",
            method: "POST",
            requiresAuth: true
        )
    }

    func tables() async throws -> [CafeTableResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/tables")
    }

    func createTable(_ request: CafeTableRequest) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/tables",
            method: "POST",
            body: try JSONEncoder().encode(request)
        )
    }

    func updateTable(id: Int, request: CafeTableRequest) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/tables/\(id)",
            method: "PUT",
            body: try JSONEncoder().encode(request)
        )
    }

    func updateTableStatus(id: Int, status: CafeTableStatus) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/tables/\(id)/status",
            method: "PATCH",
            body: try JSONEncoder().encode(UpdateCafeTableStatusRequest(status: status))
        )
    }

    func kitchenOrders() async throws -> [KitchenOrderResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/kitchen/orders")
    }

    func updateKitchenOrderStatus(id: Int, status: String) async throws -> KitchenOrderResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/kitchen/orders/\(id)/status",
            method: "PATCH",
            body: try JSONEncoder().encode(UpdateKitchenOrderStatusRequest(status: status))
        )
    }

    func deleteTable(id: Int) async throws {
        try await NetworkClient.shared.requestVoid(
            endpoint: "/api/tables/\(id)",
            method: "DELETE"
        )
    }
}
