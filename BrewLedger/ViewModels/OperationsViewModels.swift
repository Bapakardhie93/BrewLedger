import Foundation
import Combine

@MainActor
final class IngredientViewModel: ObservableObject {
    @Published var ingredients: [IngredientResponse] = []
    @Published var suppliers: [SupplierResponse] = []
    @Published var stockRequests: [StockRequestResponse] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let ingredientRequest = OperationsService.shared.ingredients()
            async let supplierRequest = OperationsService.shared.suppliers()
            ingredients = try await ingredientRequest
            suppliers = try await supplierRequest
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func create(_ request: CreateIngredientRequest) async throws {
        _ = try await OperationsService.shared.createIngredient(request)
        await load()
    }

    func update(id: Int, request: CreateIngredientRequest) async throws {
        _ = try await IngredientService.shared.update(id: id, request: request)
        await load()
    }

    func loadStockRequests() async {
        do {
            stockRequests = try await OperationsService.shared.stockRequests()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func requestStock(_ request: CreateStockRequest) async throws {
        _ = try await OperationsService.shared.createStockRequest(request)
        await loadStockRequests()
    }

    func process(_ request: StockRequestResponse) async {
        do {
            _ = try await OperationsService.shared.processStockRequest(id: request.id)
            await loadStockRequests()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func complete(_ request: StockRequestResponse) async {
        do {
            _ = try await OperationsService.shared.completeStockRequest(id: request.id)
            await loadStockRequests()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

typealias IngredientFormViewModel = IngredientViewModel

@MainActor
final class SupplierViewModel: ObservableObject {
    @Published var suppliers: [SupplierResponse] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            suppliers = try await OperationsService.shared.suppliers()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func create(_ request: CreateSupplierRequest) async throws {
        _ = try await OperationsService.shared.createSupplier(request)
        await load()
    }

    func update(id: Int, request: UpdateSupplierRequest) async throws {
        _ = try await OperationsService.shared.updateSupplier(id: id, request: request)
        await load()
    }

    func delete(_ supplier: SupplierResponse) async {
        do {
            try await OperationsService.shared.deleteSupplier(id: supplier.id)
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

@MainActor
final class ApprovalViewModel: ObservableObject {
    @Published var orders: [PurchaseOrderResponse] = []
    @Published var ingredientApprovals: [ApprovalRequest] = []
    @Published var stockRequests: [StockRequestResponse] = []
    @Published var isLoading = false
    @Published var processingID: Int?
    @Published var errorMessage: String?
    @Published var successMessage: String?

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            orders = try await OperationsService.shared.approvals()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func approve(_ order: PurchaseOrderResponse) async {
        processingID = order.id
        defer { processingID = nil }
        do {
            try await OperationsService.shared.approvePurchaseOrder(id: order.id)
            await load()
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            errorMessage = "Anda tidak memiliki izin untuk memproses pengajuan ini."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reject(_ order: PurchaseOrderResponse, reason: String) async {
        processingID = order.id
        defer { processingID = nil }
        do {
            try await OperationsService.shared.rejectPurchaseOrder(
                id: order.id,
                reason: reason
            )
            await load()
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            errorMessage = "Anda tidak memiliki izin untuk memproses pengajuan ini."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadIngredientApprovals() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        do {
            ingredientApprovals = try await ApprovalService.shared.approvals()
                .filter { $0.type == "NEW_INGREDIENT" && $0.status == "PENDING" }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadManagementApprovals() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        successMessage = nil
        defer { isLoading = false }

        async let stockRequest = OperationsService.shared.stockRequests()
        async let approvalRequest = ApprovalService.shared.approvals()

        do {
            stockRequests = try await stockRequest
        } catch {
            errorMessage = error.localizedDescription
            stockRequests = []
        }

        do {
            ingredientApprovals = try await approvalRequest
                .filter { !["APPROVED", "REJECTED", "COMPLETED"].contains($0.status.uppercased()) }
        } catch {
            if errorMessage == nil {
                errorMessage = error.localizedDescription
            }
            ingredientApprovals = []
        }
    }

    func approve(_ approval: ApprovalRequest) async {
        processingID = approval.id
        errorMessage = nil
        defer { processingID = nil }
        do {
            try await ApprovalService.shared.approve(id: approval.id)
            successMessage = "Pengajuan \(approval.requestNumber ?? "REQ-\(approval.id)") berhasil di-approve."
            await loadManagementApprovals()
            NotificationCenter.default.post(name: .stockRequestsChanged, object: nil)
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            errorMessage = "Anda tidak memiliki izin untuk memproses pengajuan ini."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reject(_ approval: ApprovalRequest, reason: String) async {
        processingID = approval.id
        errorMessage = nil
        defer { processingID = nil }
        do {
            try await ApprovalService.shared.reject(id: approval.id, reason: reason)
            successMessage = "Pengajuan \(approval.requestNumber ?? "REQ-\(approval.id)") berhasil ditolak."
            await loadManagementApprovals()
            NotificationCenter.default.post(name: .stockRequestsChanged, object: nil)
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            errorMessage = "Anda tidak memiliki izin untuk memproses pengajuan ini."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func process(_ request: StockRequestResponse) async {
        processingID = request.id
        errorMessage = nil
        successMessage = nil
        defer { processingID = nil }

        do {
            let updated = try await OperationsService.shared.processStockRequest(id: request.id)
            successMessage = "Pengajuan \(updated.requestNumber) berhasil diproses."
            await loadManagementApprovals()
            NotificationCenter.default.post(name: .stockRequestsChanged, object: nil)
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            errorMessage = "Anda tidak memiliki izin untuk memproses pengajuan ini."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func complete(_ request: StockRequestResponse) async {
        processingID = request.id
        errorMessage = nil
        successMessage = nil
        defer { processingID = nil }

        do {
            let updated = try await OperationsService.shared.completeStockRequest(id: request.id)
            successMessage = "Pengajuan \(updated.requestNumber) berhasil diselesaikan."
            await loadManagementApprovals()
            NotificationCenter.default.post(name: .stockRequestsChanged, object: nil)
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            errorMessage = "Anda tidak memiliki izin untuk menyelesaikan pengajuan ini."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func reject(_ request: StockRequestResponse, reason: String? = nil) async {
        processingID = request.id
        errorMessage = nil
        successMessage = nil
        defer { processingID = nil }

        do {
            let updated = try await OperationsService.shared.rejectStockRequest(
                id: request.id,
                reason: reason
            )
            successMessage = "Pengajuan \(updated.requestNumber) berhasil ditolak."
            await loadManagementApprovals()
            NotificationCenter.default.post(name: .stockRequestsChanged, object: nil)
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            errorMessage = "Anda tidak memiliki izin untuk menolak pengajuan ini."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

@MainActor
final class TransactionViewModel: ObservableObject {
    @Published var transactions: [TransactionResponse] = []
    @Published var selectedTransaction: TransactionResponse?
    @Published var isLoading = false
    @Published var isLoadingDetail = false
    @Published var errorMessage: String?

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            transactions = try await OperationsService.shared.transactions()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadDetail(id: Int) async {
        isLoadingDetail = true
        defer { isLoadingDetail = false }
        do {
            selectedTransaction = try await OperationsService.shared.transaction(id: id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func void(id: Int) async throws {
        errorMessage = nil
        try await OperationsService.shared.voidTransaction(id: id)
        await load()
        await loadDetail(id: id)
    }
}

@MainActor
final class CafeTableViewModel: ObservableObject {
    @Published var tables: [CafeTableResponse] = []
    @Published var isLoading = false
    @Published var processingID: Int?
    @Published var errorMessage: String?

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            tables = try await OperationsService.shared.tables()
                .sorted { $0.number.localizedStandardCompare($1.number) == .orderedAscending }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func create(_ request: CafeTableRequest) async throws {
        try await OperationsService.shared.createTable(request)
        await load()
    }

    func update(id: Int, request: CafeTableRequest) async throws {
        try await OperationsService.shared.updateTable(id: id, request: request)
        await load()
    }

    func updateStatus(_ table: CafeTableResponse, status: CafeTableStatus) async {
        processingID = table.id
        errorMessage = nil
        defer { processingID = nil }

        do {
            try await OperationsService.shared.updateTableStatus(id: table.id, status: status)
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ table: CafeTableResponse) async {
        processingID = table.id
        errorMessage = nil
        defer { processingID = nil }

        do {
            try await OperationsService.shared.deleteTable(id: table.id)
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
