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
    @Published var isLoading = false
    @Published var processingID: Int?
    @Published var errorMessage: String?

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
}
