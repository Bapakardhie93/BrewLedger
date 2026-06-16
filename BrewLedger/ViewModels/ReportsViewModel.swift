import Foundation
import Combine

@MainActor
final class ReportsViewModel: ObservableObject {
    @Published var salesReport: SalesReportResponse?
    @Published var purchasesReport: PurchasesReportResponse?
    @Published var inventoryReport: InventoryReportResponse?

    @Published var startDate: Date = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
    @Published var endDate: Date = Date()

    @Published var isLoading = false
    @Published var errorMessage: String?

    private let reportsService = ReportsService.shared

    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter
    }

    var startDateString: String {
        dateFormatter.string(from: startDate)
    }

    var endDateString: String {
        dateFormatter.string(from: endDate)
    }

    func loadSalesReport() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            salesReport = try await reportsService.getSalesReport(
                startDate: startDateString,
                endDate: endDateString
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadPurchasesReport() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            purchasesReport = try await reportsService.getPurchasesReport(
                startDate: startDateString,
                endDate: endDateString
            )
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadInventoryReport() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            inventoryReport = try await reportsService.getInventoryReport()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func downloadSalesReportCSV() async throws -> String {
        try await reportsService.downloadSalesReportCSV(
            startDate: startDateString,
            endDate: endDateString
        )
    }

    func downloadPurchasesReportCSV() async throws -> String {
        try await reportsService.downloadPurchasesReportCSV(
            startDate: startDateString,
            endDate: endDateString
        )
    }

    func downloadInventoryReportCSV() async throws -> String {
        try await reportsService.downloadInventoryReportCSV()
    }
}
