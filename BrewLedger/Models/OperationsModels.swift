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
    let useCustomHpp: Bool
    let customHpp: Double
    let margin: Double
    let recipeItems: [ProductRecipeItemRequest]
}

struct UpdateProductRequest: Codable {
    let code: String
    let name: String
    let categoryId: Int
    let sellingPrice: Double
    let description: String?
    let active: Bool
    let useCustomHpp: Bool
    let customHpp: Double
    let margin: Double
    let recipeItems: [ProductRecipeItemRequest]
}

typealias ProductRequest = CreateProductRequest

struct ProductRecipeItemRequest: Codable, Identifiable {
    var id: UUID = UUID()
    let ingredientId: Int
    let quantityRequired: Double

    enum CodingKeys: String, CodingKey {
        case ingredientId, quantityRequired
    }
}

struct ProductRecipeItemResponse: Codable, Identifiable {
    let id: Int?
    let productName: String?
    let ingredientId: Int?
    let ingredientCode: String?
    let ingredientName: String?
    let unit: String?
    let quantityRequired: Double
    let unitCost: Double?
    let subtotal: Double?

    var stableID: String { "\(ingredientId ?? id ?? 0)-\(quantityRequired)" }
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
    let purchasePrice: Double?
    let packSize: Double?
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
    let purchasePrice: Double
    let packSize: Double
}

typealias IngredientRequest = CreateIngredientRequest

struct WarehouseResponse: Codable {
    let generatedAt: String?
    let totalIngredients: Int?
    let totalStock: Double?
    let lowStockCount: Int?
    let requestApprovalCount: Int?
    let inventory: [WarehouseIngredientResponse]?
    let stockMovements: [StockMovementResponse]?
    let currentUser: UserResponse?
}

struct WarehouseIngredientResponse: Codable, Identifiable {
    let id: Int
    let code: String
    let name: String
    let unit: String
    let currentStock: Double
    let minimumStock: Double
    let costPrice: Double
    let purchasePrice: Double?
    let packSize: Double?
    let supplierName: String
    let stockStatus: String
    let active: Bool
}

struct NewIngredientPayload: Codable {
    let code: String
    let name: String
    let supplierId: Int
    let supplierName: String?
    let unit: String
    let minimumStock: Double
    let costPrice: Double
    let purchasePrice: Double
    let packSize: Double
}

struct ApprovalRequest: Codable, Identifiable {
    let id: Int
    let requestNumber: String?
    let type: String
    let status: String
    let payloadJson: String
    let approvedByUsername: String?
    let reason: String?
    let rejectReason: String?
    let referenceId: Int?
    let requestedByName: String?
    let requestedByUsername: String?
    let requestedByRole: String?
    let targetRole: String?
    let requiredApprovalRole: String?
    let requestedAt: String?
    let createdAt: String?

    var submittedAt: String? { requestedAt ?? createdAt }

    var ingredientPayload: NewIngredientPayload? {
        guard let data = payloadJson.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(NewIngredientPayload.self, from: data)
    }
}

struct RejectApprovalRequest: Encodable {
    let reason: String
    let rejectReason: String

    init(reason: String) {
        self.reason = reason
        self.rejectReason = reason
    }
}

struct StockRequestResponse: Decodable, Identifiable {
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
    let requestedByUsername: String?
    let requestedByRole: String?
    let createdByRole: String?
    let targetRole: String?
    let assignedRole: String?
    let requiredApprovalRole: String?
    let type: String?
    let rejectReason: String?
    let requestedAt: String
    let processedByName: String?
    let processedAt: String?
    let completedAt: String?

    enum CodingKeys: String, CodingKey {
        case id, requestNumber, ingredientId, ingredientCode, ingredientName
        case unit, ingredientUnit, requestedQuantity, notes, status
        case requestedByName, requestedBy, requestedByUsername, requestedByRole
        case createdByRole, targetRole, assignedRole, requiredApprovalRole
        case type, rejectReason
        case requestedAt, processedByName, processedBy, processedAt, completedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        requestNumber = try container.decode(String.self, forKey: .requestNumber)
        ingredientId = try container.decode(Int.self, forKey: .ingredientId)
        ingredientCode = try container.decode(String.self, forKey: .ingredientCode)
        ingredientName = try container.decode(String.self, forKey: .ingredientName)
        unit = try container.decodeIfPresent(String.self, forKey: .unit)
            ?? container.decodeIfPresent(String.self, forKey: .ingredientUnit)
            ?? ""
        requestedQuantity = try container.decode(Double.self, forKey: .requestedQuantity)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        status = try container.decode(String.self, forKey: .status)
        requestedByName = try container.decodeIfPresent(String.self, forKey: .requestedByName)
            ?? container.decodeIfPresent(String.self, forKey: .requestedBy)
            ?? "-"
        requestedByUsername = try container.decodeIfPresent(String.self, forKey: .requestedByUsername)
            ?? container.decodeIfPresent(String.self, forKey: .requestedBy)
        requestedByRole = try container.decodeIfPresent(String.self, forKey: .requestedByRole)
        createdByRole = try container.decodeIfPresent(String.self, forKey: .createdByRole)
        targetRole = try container.decodeIfPresent(String.self, forKey: .targetRole)
        assignedRole = try container.decodeIfPresent(String.self, forKey: .assignedRole)
        requiredApprovalRole = try container.decodeIfPresent(String.self, forKey: .requiredApprovalRole)
        type = try container.decodeIfPresent(String.self, forKey: .type)
        rejectReason = try container.decodeIfPresent(String.self, forKey: .rejectReason)
        requestedAt = try container.decode(String.self, forKey: .requestedAt)
        processedByName = try container.decodeIfPresent(String.self, forKey: .processedByName)
            ?? container.decodeIfPresent(String.self, forKey: .processedBy)
        processedAt = try container.decodeIfPresent(String.self, forKey: .processedAt)
        completedAt = try container.decodeIfPresent(String.self, forKey: .completedAt)
    }
}

struct CreateStockRequest: Codable {
    let ingredientId: Int
    let requestedQuantity: Double
    let notes: String?
}

enum StockUpdateType: String, CaseIterable, Identifiable {
    case addition = "PENAMBAHAN"
    case correction = "KOREKSI"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .addition: return "Penambahan stok"
        case .correction: return "Koreksi stok"
        }
    }
}

struct WarehouseStockUpdateRequest {
    let ingredientId: Int
    let requestedQuantity: Double
    let updateType: StockUpdateType
    let reason: String
    let additionalNotes: String?

    var backendRequest: CreateStockRequest {
        let extra = additionalNotes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let noteParts = [
            "Jenis update: \(updateType.title)",
            "Alasan: \(reason)",
            extra.flatMap { $0.isEmpty ? nil : "Catatan: \($0)" }
        ].compactMap { $0 }

        return CreateStockRequest(
            ingredientId: ingredientId,
            requestedQuantity: requestedQuantity,
            notes: noteParts.joined(separator: "\n")
        )
    }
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

enum CafeTableStatus: String, Codable, CaseIterable, Identifiable {
    case available = "AVAILABLE"
    case occupied = "OCCUPIED"
    case reserved = "RESERVED"
    case cleaning = "CLEANING"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .available: return "Tersedia"
        case .occupied: return "Terisi"
        case .reserved: return "Dipesan"
        case .cleaning: return "Dibersihkan"
        }
    }
}

struct CafeTableResponse: Codable, Identifiable {
    let id: Int
    let number: String
    let capacity: Int
    let location: String
    let status: CafeTableStatus
}

struct CafeTableRequest: Codable {
    let number: String
    let capacity: Int
    let location: String
    let status: CafeTableStatus
}

struct UpdateCafeTableStatusRequest: Codable {
    let status: CafeTableStatus
}

struct KitchenOrderResponse: Decodable, Identifiable {
    let id: Int
    let orderNumber: String?
    let transactionId: Int?
    let transactionNumber: String?
    let invoiceNumber: String?
    let tableNumber: String?
    let status: String
    let createdAt: String?
    let updatedAt: String?
    let completedAt: String?
    let customerName: String?
    let cashierName: String?
    let total: Double?
    let paymentMethod: String?
    let items: [KitchenOrderItemResponse]

    enum CodingKeys: String, CodingKey {
        case id, orderId, kitchenOrderId, orderNumber, transactionId
        case transactionNumber, invoiceNumber, tableNumber, status
        case createdAt, updatedAt, completedAt, customerName, cashierName
        case total, paymentMethod, items, orderItems
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int.self, forKey: .id)
            ?? container.decodeIfPresent(Int.self, forKey: .orderId)
            ?? container.decodeIfPresent(Int.self, forKey: .kitchenOrderId)
            ?? 0
        orderNumber = try container.decodeIfPresent(String.self, forKey: .orderNumber)
        transactionId = try container.decodeIfPresent(Int.self, forKey: .transactionId)
        transactionNumber = try container.decodeIfPresent(String.self, forKey: .transactionNumber)
        invoiceNumber = try container.decodeIfPresent(String.self, forKey: .invoiceNumber)
        tableNumber = try container.decodeIfPresent(String.self, forKey: .tableNumber)
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "WAITING"
        createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
        updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt)
        completedAt = try container.decodeIfPresent(String.self, forKey: .completedAt)
        customerName = try container.decodeIfPresent(String.self, forKey: .customerName)
        cashierName = try container.decodeIfPresent(String.self, forKey: .cashierName)
        total = try container.decodeIfPresent(Double.self, forKey: .total)
        paymentMethod = try container.decodeIfPresent(String.self, forKey: .paymentMethod)
        items = try container.decodeIfPresent([KitchenOrderItemResponse].self, forKey: .items)
            ?? container.decodeIfPresent([KitchenOrderItemResponse].self, forKey: .orderItems)
            ?? []
    }

    var displayNumber: String {
        orderNumber ?? transactionNumber ?? invoiceNumber ?? "ORDER-\(id)"
    }

    var displayDate: String? {
        createdAt ?? updatedAt ?? completedAt
    }
}

struct KitchenOrderItemResponse: Decodable, Identifiable {
    var id: String { "\(productId ?? 0)-\(productName)-\(quantity)" }

    let productId: Int?
    let productName: String
    let quantity: Int
    let notes: String?

    enum CodingKeys: String, CodingKey {
        case productId, productName, name, quantity, notes
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        productId = try container.decodeIfPresent(Int.self, forKey: .productId)
        productName = try container.decodeIfPresent(String.self, forKey: .productName)
            ?? container.decodeIfPresent(String.self, forKey: .name)
            ?? "Produk"
        quantity = try container.decodeIfPresent(Int.self, forKey: .quantity) ?? 0
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
    }
}

struct UpdateKitchenOrderStatusRequest: Codable {
    let status: String
}
