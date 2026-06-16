import Foundation

struct PosCatalogResponse: Codable {
    let cashierName: String
    let taxRate: Double
    let paymentMethods: [String]
    let products: [PosProductResponse]
}

struct PosProductResponse: Codable, Identifiable {
    let id: Int
    let code: String
    let name: String
    let categoryName: String
    let sellingPrice: Double
    let available: Bool
    let maximumOrderQuantity: Int?

    var stockStatus: PosStockStatus {
        guard available else { return .unavailable }
        guard let maximumOrderQuantity else { return .safe }
        return maximumOrderQuantity <= 5 ? .low : .safe
    }
}

enum PosStockStatus {
    case safe
    case low
    case unavailable

    var title: String {
        switch self {
        case .safe: return "Stok Aman"
        case .low: return "Stok Menipis"
        case .unavailable: return "Stok Habis"
        }
    }
}

struct PosCheckoutRequest: Codable {
    let transactionType: String
    let paymentMethod: String
    let notes: String?
    let discountAmount: Double
    let discountNotes: String?
    let customerName: String?
    let tableNumber: String?
    let cashReceived: Double?
    let items: [PosCheckoutItemRequest]
}

struct PosCheckoutItemRequest: Codable {
    let productId: Int
    let quantity: Int
    let notes: String?
}

struct OpenCashierShiftRequest: Codable {
    let userId: Int?
    let openingCash: Double
    let notes: String?

    init(userId: Int? = nil, openingCash: Double, notes: String?) {
        self.userId = userId
        self.openingCash = openingCash
        self.notes = notes
    }
}

struct CloseCashierShiftRequest: Codable {
    let closingCash: Double
    let notes: String?
}

struct CashierShiftResponse: Decodable, Identifiable {
    let id: Int
    let status: String
    let cashierName: String?
    let openedAt: String?
    let closedAt: String?
    let openingCash: Double?
    let closingCash: Double?
    let expectedCash: Double?
    let cashDifference: Double?
    let notes: String?
    let cashierId: Int?
    let cashierUsername: String?
    let cashierRole: String?

    enum CodingKeys: String, CodingKey {
        case id, shiftId, status, cashierName, userName, fullName
        case openedAt, openTime, closedAt, closeTime, openingCash, closingCash
        case expectedCash, cashDifference, notes
        case cashierId, userId, cashierUsername, username, cashierRole, role
    }

    init(
        id: Int,
        status: String,
        cashierName: String? = nil,
        openedAt: String? = nil,
        closedAt: String? = nil,
        openingCash: Double? = nil,
        closingCash: Double? = nil,
        expectedCash: Double? = nil,
        cashDifference: Double? = nil,
        notes: String? = nil,
        cashierId: Int? = nil,
        cashierUsername: String? = nil,
        cashierRole: String? = nil
    ) {
        self.id = id
        self.status = status
        self.cashierName = cashierName
        self.openedAt = openedAt
        self.closedAt = closedAt
        self.openingCash = openingCash
        self.closingCash = closingCash
        self.expectedCash = expectedCash
        self.cashDifference = cashDifference
        self.notes = notes
        self.cashierId = cashierId
        self.cashierUsername = cashierUsername
        self.cashierRole = cashierRole
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int.self, forKey: .id)
            ?? container.decodeIfPresent(Int.self, forKey: .shiftId)
            ?? 0
        status = try container.decode(String.self, forKey: .status)
        cashierName = try container.decodeIfPresent(String.self, forKey: .cashierName)
            ?? container.decodeIfPresent(String.self, forKey: .userName)
            ?? container.decodeIfPresent(String.self, forKey: .fullName)
        openedAt = try container.decodeIfPresent(String.self, forKey: .openedAt)
            ?? container.decodeIfPresent(String.self, forKey: .openTime)
        closedAt = try container.decodeIfPresent(String.self, forKey: .closedAt)
            ?? container.decodeIfPresent(String.self, forKey: .closeTime)
        openingCash = try container.decodeIfPresent(Double.self, forKey: .openingCash)
        closingCash = try container.decodeIfPresent(Double.self, forKey: .closingCash)
        expectedCash = try container.decodeIfPresent(Double.self, forKey: .expectedCash)
        cashDifference = try container.decodeIfPresent(Double.self, forKey: .cashDifference)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        cashierId = try container.decodeIfPresent(Int.self, forKey: .cashierId)
            ?? container.decodeIfPresent(Int.self, forKey: .userId)
        cashierUsername = try container.decodeIfPresent(String.self, forKey: .cashierUsername)
            ?? container.decodeIfPresent(String.self, forKey: .username)
        cashierRole = try container.decodeIfPresent(String.self, forKey: .cashierRole)
            ?? container.decodeIfPresent(String.self, forKey: .role)
    }

    var isOpen: Bool {
        status.uppercased() == "OPEN"
    }
}

struct StockMovementResponse: Codable, Identifiable {
    let id: Int
    let ingredientName: String
    let movementType: String
    let quantity: Double
    let stockBefore: Double
    let stockAfter: Double
    let referenceNumber: String?
    let movementDate: String
}
