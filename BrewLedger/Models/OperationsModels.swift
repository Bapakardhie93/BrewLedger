import Foundation

struct CategoryResponse: Codable, Identifiable {
    let id: Int
    let name: String
    let description: String?
    let active: Bool
}

struct CreateProductRequest: Codable {
    let code: String
    let name: String
    let categoryId: Int
    let sellingPrice: Double
    let description: String?
}

struct UpdateProductRequest: Codable {
    let code: String
    let name: String
    let categoryId: Int
    let sellingPrice: Double
    let description: String?
    let active: Bool
}

struct SupplierResponse: Codable, Identifiable {
    let id: Int
    let name: String
    let contactPerson: String?
    let phone: String?
    let email: String?
    let address: String?
    let active: Bool
}

struct CreateSupplierRequest: Codable {
    let name: String
    let contactPerson: String?
    let phone: String?
    let email: String?
    let address: String?
}

struct UpdateSupplierRequest: Codable {
    let name: String
    let contactPerson: String?
    let phone: String?
    let email: String?
    let address: String?
    let active: Bool
}

struct IngredientResponse: Codable, Identifiable {
    let id: Int
    let code: String
    let name: String
    let supplierName: String
    let unit: String
    let currentStock: Double
    let minimumStock: Double
    let costPrice: Double
    let active: Bool

    var isLowStock: Bool { currentStock <= minimumStock }
}

struct CreateIngredientRequest: Codable {
    let code: String
    let name: String
    let supplierId: Int
    let unit: String
    let minimumStock: Double
    let costPrice: Double
}

struct StockRequestResponse: Codable, Identifiable {
    let id: Int
    let requestNumber: String
    let ingredientId: Int
    let ingredientCode: String
    let ingredientName: String
    let unit: String
    let requestedQuantity: Double
    let notes: String?
    let status: String
    let requestedByName: String
    let requestedAt: String
    let processedByName: String?
    let processedAt: String?
    let completedAt: String?
}

struct CreateStockRequest: Codable {
    let ingredientId: Int
    let requestedQuantity: Double
    let notes: String?
}

struct PurchaseOrderResponse: Codable, Identifiable {
    let id: Int
    let poNumber: String
    let supplierName: String
    let orderDate: String
    let status: String
    let notes: String?
    let items: [PurchaseOrderItem]?
}

struct PurchaseOrderItem: Codable, Identifiable {
    let id: Int
    let ingredientName: String
    let quantity: Double
    let unitPrice: Double
    let subtotal: Double
}

struct ApprovalRejectRequest: Codable {
    let reason: String
}

struct TransactionResponse: Codable, Identifiable {
    let id: Int
    let transactionNumber: String?
    let invoiceNumber: String?
    let subtotal: Double
    let tax: Double
    let total: Double
    let items: [TransactionItem]
    let transactionDate: String?
    let status: String?
    let transactionType: String?
    let paymentMethod: String?
    let cashierName: String?
    let customerName: String?

    var displayNumber: String {
        transactionNumber ?? invoiceNumber ?? "TRX-\(id)"
    }
}

struct TransactionItem: Codable, Identifiable {
    var id: String { "\(productId)-\(productName)-\(quantity)" }

    let productId: Int
    let productName: String
    let quantity: Int
    let unitPrice: Double
    let subtotal: Double
}
