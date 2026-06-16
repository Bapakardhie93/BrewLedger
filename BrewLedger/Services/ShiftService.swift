import Foundation

final class ShiftService {
    static let shared = ShiftService()

    func shifts() async throws -> [CashierShiftResponse] {
        try await NetworkClient.shared.request(endpoint: "/api/cashier-shifts")
    }

    func openShift(
        for userId: Int,
        openingCash: Double,
        notes: String?
    ) async throws -> CashierShiftResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/cashier-shifts/open?userId=\(userId)",
            method: "POST",
            body: try JSONEncoder().encode(
                OpenCashierShiftRequest(
                    userId: userId,
                    openingCash: openingCash,
                    notes: notes
                )
            )
        )
    }

    func closeShift(
        id: Int,
        closingCash: Double,
        notes: String?
    ) async throws -> CashierShiftResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/cashier-shifts/\(id)/close",
            method: "POST",
            body: try JSONEncoder().encode(
                CloseCashierShiftRequest(
                    closingCash: closingCash,
                    notes: notes
                )
            )
        )
    }
}
