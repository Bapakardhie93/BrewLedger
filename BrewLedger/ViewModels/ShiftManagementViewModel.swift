import Foundation
import Combine

@MainActor
final class ShiftManagementViewModel: ObservableObject {
    @Published var users: [UserResponse] = []
    @Published var shifts: [CashierShiftResponse] = []
    @Published var isLoading = false
    @Published var processingUserID: Int?
    @Published var processingShiftID: Int?
    @Published var errorMessage: String?
    @Published var successMessage: String?

    var shiftEligibleUsers: [UserResponse] {
        users
            .filter { ["KASIR", "GUDANG"].contains($0.normalizedRole) }
            .sorted { $0.fullName.localizedStandardCompare($1.fullName) == .orderedAscending }
    }

    func activeShift(for user: UserResponse) -> CashierShiftResponse? {
        shifts.first { shift in
            shift.isOpen && matches(shift: shift, user: user)
        }
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        async let userRequest = UserService.shared.getAllUsers()
        async let shiftRequest = ShiftService.shared.shifts()

        do {
            users = try await userRequest
        } catch {
            errorMessage = error.localizedDescription
            users = []
        }

        do {
            shifts = try await shiftRequest
        } catch {
            if errorMessage == nil {
                errorMessage = error.localizedDescription
            }
            shifts = []
        }
    }

    func openShift(for user: UserResponse, openingCash: Double, notes: String) async {
        processingUserID = user.id
        errorMessage = nil
        successMessage = nil
        defer { processingUserID = nil }

        do {
            _ = try await ShiftService.shared.openShift(
                for: user.id,
                openingCash: max(0, openingCash),
                notes: notes.nilIfBlank
            )
            successMessage = "Shift \(user.fullName) berhasil diaktifkan."
            await load()
        } catch APIError.serverError(let statusCode, _) where statusCode == 409 {
            errorMessage = "\(user.fullName) sudah memiliki shift aktif. Refresh daftar shift untuk melihat status terbaru."
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func closeShift(_ shift: CashierShiftResponse, closingCash: Double, notes: String) async {
        processingShiftID = shift.id
        errorMessage = nil
        successMessage = nil
        defer { processingShiftID = nil }

        do {
            _ = try await ShiftService.shared.closeShift(
                id: shift.id,
                closingCash: max(0, closingCash),
                notes: notes.nilIfBlank
            )
            successMessage = "Shift berhasil ditutup."
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func matches(shift: CashierShiftResponse, user: UserResponse) -> Bool {
        if shift.cashierId == user.id {
            return true
        }

        let identifiers = [
            user.username.normalizedIdentity,
            user.fullName.normalizedIdentity
        ]

        let shiftIdentifiers = [
            shift.cashierUsername?.normalizedIdentity,
            shift.cashierName?.normalizedIdentity
        ].compactMap { $0 }

        return shiftIdentifiers.contains { identifiers.contains($0) }
    }
}

private extension String {
    var nilIfBlank: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
