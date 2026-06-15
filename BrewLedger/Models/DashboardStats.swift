import Foundation

struct DashboardStats: Codable {
    let generatedAt: String
    let todaySales: Double
    let salesChangePercentage: Double
    let todayTransactions: Int
    let transactionChangePercentage: Double
    let criticalStockCount: Int
    let pendingApprovalCount: Int
    let activeUsers: Int
    let totalProducts: Int
    let totalIngredients: Int
    let totalSuppliers: Int
    let totalTransactions: Int
    let totalSales: Double
    let totalStockMovements: Int
    let topSellingProducts: [TopSellingProduct]
    let recentStockMovements: [RecentStockMovement]
    let recentTransactions: [RecentTransaction]
    let topMovingIngredients: [TopMovingIngredient]
    let lastSevenDays: [DailySales]
    let salesByCategory: [CategorySales]
    let criticalStocks: [CriticalStock]
}

struct TopSellingProduct: Codable, Identifiable {
    var id: String { productName }

    let productName: String
    let quantitySold: Int
    let revenue: Double
}

struct RecentStockMovement: Codable, Identifiable {
    var id: String {
        "\(displayName)-\(type)-\(quantity)"
    }

    let productName: String?
    let ingredientName: String?
    let type: String
    let quantity: Double

    var displayName: String {
        ingredientName ?? productName ?? "Bahan baku"
    }
}

struct RecentTransaction: Codable, Identifiable {
    let id: Int
    let invoiceNumber: String
    let customerName: String
    let cashierName: String
    let transactionDate: String
    let total: Double
    let status: String
    let transactionType: String
    let paymentMethod: String
}

struct TopMovingIngredient: Codable, Identifiable {
    var id: String { ingredientName }

    let ingredientName: String
    let totalQuantityIn: Double
    let totalQuantityOut: Double
    let totalQuantityMoved: Double
    let movementCount: Int
}

struct DailySales: Codable, Identifiable {
    var id: String { date }

    let date: String
    let dayLabel: String
    let sales: Double
    let transactionCount: Int
}

struct CategorySales: Codable, Identifiable {
    var id: String { categoryName }

    let categoryName: String
    let quantitySold: Int
    let revenue: Double
    let percentage: Double
}

struct CriticalStock: Codable, Identifiable {
    var id: Int { ingredientId }

    let ingredientId: Int
    let code: String
    let name: String
    let unit: String
    let currentStock: Double
    let minimumStock: Double
    let shortage: Double
}
