import Foundation

struct SalesReportResponse: Codable {
    let totalSalesAmount: Double
    let totalTransactions: Int
    let averageTransactionValue: Double
    let taxAmount: Double
    let totalCogs: Double
    let grossProfit: Double
    let grossProfitMargin: Double
    let dailySales: [DailySalesReportItem]
    let salesByProduct: [ProductSalesReportItem]
}

struct DailySalesReportItem: Codable, Identifiable {
    var id: String { date }
    let date: String
    let totalSales: Double
    let transactionCount: Int
    let totalCogs: Double
    let grossProfit: Double
}

struct ProductSalesReportItem: Codable, Identifiable {
    var id: String { productName }
    let productName: String
    let quantitySold: Int
    let totalRevenue: Double
    let totalCogs: Double
    let grossProfit: Double
}

struct PurchasesReportResponse: Codable {
    let totalPurchaseAmount: Double
    let totalOrders: Int
    let receivedOrders: Int
    let draftOrders: Int
    let purchaseBySupplier: [SupplierPurchaseReportItem]
    let dailyPurchases: [DailyPurchaseReportItem]
}

struct SupplierPurchaseReportItem: Codable, Identifiable {
    var id: String { supplierName }
    let supplierName: String
    let orderCount: Int
    let totalSpent: Double
}

struct DailyPurchaseReportItem: Codable, Identifiable {
    var id: String { date }
    let date: String
    let totalSpent: Double
    let orderCount: Int
}

struct InventoryReportResponse: Codable {
    let totalIngredients: Int
    let lowStockIngredientsCount: Int
    let totalInventoryValue: Double
    let ingredientStockStatus: [IngredientStockStatusReportItem]
}

struct IngredientStockStatusReportItem: Codable, Identifiable {
    var id: Int { ingredientId }
    let ingredientId: Int
    let ingredientCode: String
    let ingredientName: String
    let currentStock: Double
    let minimumStock: Double
    let costPrice: Double
    let totalValue: Double
    let isLowStock: Bool
}
