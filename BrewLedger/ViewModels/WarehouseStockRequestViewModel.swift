import Combine
import Foundation

@MainActor
final class WarehouseStockRequestViewModel: ObservableObject {
    @Published var requests: [StockRequestResponse] = []
    @Published var isLoading = false
    @Published var isSubmitting = false
    @Published var processingID: Int?
    @Published var errorMessage: String?
    @Published var successMessage: String?

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            requests = try await OperationsService.shared.stockRequests()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func submit(_ request: WarehouseStockUpdateRequest) async -> Bool {
        isSubmitting = true
        errorMessage = nil
        successMessage = nil
        defer { isSubmitting = false }

        do {
            let response = try await OperationsService.shared.submitWarehouseStockUpdate(request)
            successMessage = "Permintaan \(response.requestNumber) berhasil dikirim dan menunggu proses persetujuan."
            await load()
            NotificationCenter.default.post(name: .stockRequestsChanged, object: nil)
            return true
        } catch APIError.serverError(let statusCode, let message) where statusCode == 403 {
            errorMessage = message ?? "Role Gudang belum diizinkan backend untuk membuat stock request. Permission POST /api/stock-requests perlu disesuaikan."
            return false
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func process(_ request: StockRequestResponse) async {
        await mutate(request, actionName: "diproses") {
            try await OperationsService.shared.processStockRequest(id: request.id)
        }
    }

    func complete(_ request: StockRequestResponse) async {
        await mutate(request, actionName: "diselesaikan") {
            try await OperationsService.shared.completeStockRequest(id: request.id)
        }
    }

    func reject(_ request: StockRequestResponse, reason: String? = nil) async {
        await mutate(request, actionName: "ditolak") {
            try await OperationsService.shared.rejectStockRequest(id: request.id, reason: reason)
        }
    }

    private func mutate(
        _ request: StockRequestResponse,
        actionName: String,
        action: () async throws -> StockRequestResponse
    ) async {
        processingID = request.id
        errorMessage = nil
        successMessage = nil
        defer { processingID = nil }

        do {
            let updated = try await action()
            successMessage = "Pengajuan \(updated.requestNumber) berhasil \(actionName)."
            await load()
            NotificationCenter.default.post(name: .stockRequestsChanged, object: nil)
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            errorMessage = "Anda tidak memiliki izin untuk memproses pengajuan ini."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
