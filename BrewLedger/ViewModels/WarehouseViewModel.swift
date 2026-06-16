import Foundation
import Combine

@MainActor
final class WarehouseViewModel: ObservableObject {
    @Published var response: WarehouseResponse?
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            response = try await WarehouseService.shared.warehouse()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
