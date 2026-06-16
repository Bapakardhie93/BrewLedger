import Foundation

class ReportsService {
    static let shared = ReportsService()

    func getSalesReport(startDate: String, endDate: String) async throws -> SalesReportResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/reports/sales?startDate=\(startDate)&endDate=\(endDate)",
            method: "GET",
            requiresAuth: true
        )
    }

    func getPurchasesReport(startDate: String, endDate: String) async throws -> PurchasesReportResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/reports/purchases?startDate=\(startDate)&endDate=\(endDate)",
            method: "GET",
            requiresAuth: true
        )
    }

    func getInventoryReport() async throws -> InventoryReportResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/reports/inventory",
            method: "GET",
            requiresAuth: true
        )
    }

    func downloadSalesReportCSV(startDate: String, endDate: String) async throws -> String {
        try await NetworkClient.shared.requestText(
            endpoint: "/api/reports/sales/csv?startDate=\(startDate)&endDate=\(endDate)",
            requiresAuth: true
        )
    }

    func downloadPurchasesReportCSV(startDate: String, endDate: String) async throws -> String {
        try await NetworkClient.shared.requestText(
            endpoint: "/api/reports/purchases/csv?startDate=\(startDate)&endDate=\(endDate)",
            requiresAuth: true
        )
    }

    func downloadInventoryReportCSV() async throws -> String {
        try await NetworkClient.shared.requestText(
            endpoint: "/api/reports/inventory/csv",
            requiresAuth: true
        )
    }
}
