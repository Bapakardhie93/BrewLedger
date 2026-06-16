import Foundation
import Testing
@testable import BrewLedger

@MainActor
struct BrewLedgerTests {
    @Test func roleAccessMatchesOperationalResponsibilities() {
        #expect(SidebarDestination.products.isAvailable(for: "ROLE_KASIR"))
        #expect(SidebarDestination.tables.isAvailable(for: "ROLE_KASIR"))
        #expect(!SidebarDestination.reports.isAvailable(for: "ROLE_KASIR"))
        #expect(!SidebarDestination.shiftManagement.isAvailable(for: "ROLE_KASIR"))

        #expect(SidebarDestination.ingredients.isAvailable(for: "ROLE_GUDANG"))
        #expect(SidebarDestination.purchaseOrders.isAvailable(for: "ROLE_GUDANG"))
        #expect(SidebarDestination.dashboard.isAvailable(for: "ROLE_GUDANG"))
        #expect(SidebarDestination.stockMovements.isAvailable(for: "ROLE_GUDANG"))
        #expect(SidebarDestination.stockRequests.isAvailable(for: "ROLE_GUDANG"))
        #expect(!SidebarDestination.tables.isAvailable(for: "ROLE_GUDANG"))
        #expect(!SidebarDestination.reports.isAvailable(for: "ROLE_GUDANG"))
        #expect(!SidebarDestination.settings.isAvailable(for: "ROLE_GUDANG"))
        #expect(!SidebarDestination.users.isAvailable(for: "ROLE_GUDANG"))
        #expect(!SidebarDestination.shiftManagement.isAvailable(for: "ROLE_GUDANG"))
        #expect(!SidebarDestination.users.isAvailable(for: "ROLE_KASIR"))
        #expect(SidebarDestination.users.isAvailable(for: "MANAGEMENT"))
        #expect(SidebarDestination.users.isAvailable(for: "ROLE_MANAGEMENT"))
        #expect(SidebarDestination.shiftManagement.isAvailable(for: "ROLE_MANAGEMENT"))

        for destination in SidebarDestination.allCases where destination != .users {
            #expect(destination.isAvailable(for: "ROLE_ADMIN"))
        }
        #expect(!SidebarDestination.users.isAvailable(for: "ROLE_ADMIN"))
    }

    @Test func warehouseStockUpdateMapsMetadataIntoBackendNotes() {
        let request = WarehouseStockUpdateRequest(
            ingredientId: 4,
            requestedQuantity: 20,
            updateType: .correction,
            reason: "Hasil stok opname berbeda",
            additionalNotes: "Mohon dicek sebelum disetujui"
        ).backendRequest

        #expect(request.ingredientId == 4)
        #expect(request.requestedQuantity == 20)
        #expect(request.notes?.contains("Koreksi stok") == true)
        #expect(request.notes?.contains("Hasil stok opname berbeda") == true)
    }

    @Test func stockRequestDecodesDocumentedBackendShape() throws {
        let json = """
        {
          "id": 1,
          "requestNumber": "SR-1781626216812",
          "ingredientId": 1,
          "ingredientCode": "ING-001",
          "ingredientName": "Arabica Bean",
          "ingredientUnit": "gram",
          "requestedQuantity": 50.0,
          "notes": "Restock bar",
          "status": "REQUESTED",
          "requestedBy": "gudang_user",
          "requestedByRole": "GUDANG",
          "targetRole": "MANAGEMENT",
          "type": "STOCK_REQUEST",
          "rejectReason": null,
          "requestedAt": "2026-06-16T23:10:15",
          "processedBy": null,
          "processedAt": null,
          "completedAt": null
        }
        """

        let request = try JSONDecoder().decode(StockRequestResponse.self, from: Data(json.utf8))

        #expect(request.unit == "gram")
        #expect(request.requestedByName == "gudang_user")
        #expect(request.requestedByUsername == "gudang_user")
        #expect(request.targetRole == "MANAGEMENT")
        #expect(request.type == "STOCK_REQUEST")
        #expect(request.rejectReason == nil)
    }

    @Test func openShiftRequestMatchesManagementBackendContract() throws {
        let payload = OpenCashierShiftRequest(
            userId: 3,
            openingCash: 100_000,
            notes: "Shift pagi kasir outlet"
        )

        let data = try JSONEncoder().encode(payload)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["userId"] as? Int == 3)
        #expect(object["openingCash"] as? Double == 100_000)
        #expect(object["notes"] as? String == "Shift pagi kasir outlet")
        #expect(object["cashierId"] == nil)
        #expect(object["targetUserId"] == nil)
    }

    @Test func rejectApprovalPayloadKeepsReasonCompatibleWithBackend() throws {
        let payload = RejectApprovalRequest(reason: "Data supplier belum lengkap")

        let data = try JSONEncoder().encode(payload)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: String])

        #expect(object["reason"] == "Data supplier belum lengkap")
        #expect(object["rejectReason"] == "Data supplier belum lengkap")
    }

    @Test func newIngredientApprovalPayloadIsDecoded() throws {
        let json = """
        {
          "id": 9,
          "requestNumber": "REQ-009",
          "type": "NEW_INGREDIENT",
          "status": "PENDING",
          "payloadJson": "{\\"code\\":\\"ING-UHT\\",\\"name\\":\\"Susu UHT\\",\\"supplierId\\":2,\\"unit\\":\\"ml\\",\\"minimumStock\\":1000,\\"costPrice\\":0,\\"purchasePrice\\":24000,\\"packSize\\":1000}",
          "requestedByName": "Manajemen",
          "requestedAt": "2026-06-15T10:00:00Z"
        }
        """

        let approval = try JSONDecoder().decode(ApprovalRequest.self, from: Data(json.utf8))
        let payload = try #require(approval.ingredientPayload)

        #expect(payload.name == "Susu UHT")
        #expect(payload.purchasePrice / payload.packSize == 24)
    }

    @Test func productResponseDecodesBackendRecipeShape() throws {
        let json = """
        {
          "id": 1,
          "code": "PROD-LATTE",
          "name": "Latte",
          "categoryName": "Coffee",
          "sellingPrice": 25000,
          "description": "Milk coffee",
          "active": true,
          "useCustomHpp": false,
          "customHpp": 0,
          "calculatedHpp": 10000,
          "hpp": 10000,
          "margin": 50,
          "recommendedSellingPrice": 20000,
          "recipeItems": [
            {
              "id": 3,
              "productName": "Latte",
              "ingredientName": "Susu UHT",
              "quantityRequired": 100
            }
          ]
        }
        """

        let product = try JSONDecoder().decode(ProductResponse.self, from: Data(json.utf8))
        let recipe = try #require(product.recipeItems?.first)

        #expect(recipe.ingredientId == nil)
        #expect(recipe.ingredientName == "Susu UHT")
        #expect(product.recommendedSellingPrice == 20_000)
    }

    @Test func posCartCannotExceedBackendStockLimit() {
        let viewModel = PosViewModel()
        let product = PosProductResponse(
            id: 1,
            code: "PROD-MATCHA",
            name: "Matcha",
            categoryName: "Tea",
            sellingPrice: 25_000,
            available: true,
            maximumOrderQuantity: 1
        )

        viewModel.add(product)
        viewModel.add(product)

        #expect(viewModel.cart.first?.quantity == 1)
        #expect(viewModel.errorMessage?.contains("tidak mencukupi") == true)
    }

    @Test func cashierCheckoutRequiresOpenShift() {
        let viewModel = PosViewModel()

        #expect(!viewModel.hasOpenShift)
        #expect(!viewModel.canStartCheckout)

        viewModel.currentShift = CashierShiftResponse(
            id: 1,
            status: "OPEN",
            cashierName: "Kasir",
            openingCash: 100_000
        )

        #expect(viewModel.hasOpenShift)
        #expect(viewModel.canStartCheckout)
    }

    @Test func posProductReportsLowAndUnavailableStock() {
        let low = PosProductResponse(
            id: 1,
            code: "LOW",
            name: "Low",
            categoryName: "Test",
            sellingPrice: 1,
            available: true,
            maximumOrderQuantity: 3
        )
        let unavailable = PosProductResponse(
            id: 2,
            code: "OUT",
            name: "Out",
            categoryName: "Test",
            sellingPrice: 1,
            available: false,
            maximumOrderQuantity: 0
        )

        #expect(low.stockStatus.title == "Stok Menipis")
        #expect(unavailable.stockStatus.title == "Stok Habis")
    }

    @Test func posCheckoutPayloadUsesDocumentedFieldNamesAndNumericValues() throws {
        let request = PosCheckoutRequest(
            transactionType: "DINE_IN",
            paymentMethod: "CASH",
            notes: "Pesanan Meja 12",
            discountAmount: 5_000,
            discountNotes: "Promo Weekend",
            customerName: "Budi",
            tableNumber: "12",
            cashReceived: 50_000,
            items: [
                PosCheckoutItemRequest(productId: 1, quantity: 2, notes: "Es batu sedikit")
            ]
        )

        let object = try #require(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(request)) as? [String: Any]
        )
        let items = try #require(object["items"] as? [[String: Any]])

        #expect(object["cashReceived"] as? Double == 50_000)
        #expect(object["tableNumber"] as? String == "12")
        #expect(items.first?["productId"] as? Int == 1)
        #expect(items.first?["quantity"] as? Int == 2)
        #expect(object["transactionItems"] == nil)
    }

    @Test func conflictErrorUsesOperationalRecoveryMessage() {
        let error = APIError.serverError(statusCode: 409, message: nil)

        #expect(error.localizedDescription.contains("refresh"))
    }

    @Test func activityLogsDecodePaginatedBackendShape() throws {
        let json = """
        {
          "content": [
            {
              "id": 8,
              "timestamp": "2026-06-17T10:00:00",
              "createdBy": "manager",
              "actionType": "APPROVE_PURCHASE_ORDER",
              "description": "PO-001 disetujui"
            }
          ],
          "totalElements": 1
        }
        """

        let response = try JSONDecoder().decode(ActivityLogListResponse.self, from: Data(json.utf8))
        let log = try #require(response.logs.first)

        #expect(log.id == 8)
        #expect(log.createdAt == "2026-06-17T10:00:00")
        #expect(log.username == "manager")
        #expect(log.action == "APPROVE_PURCHASE_ORDER")
        #expect(log.details == "PO-001 disetujui")
    }

    @Test func activityLogsDecodeArrayWithNestedUser() throws {
        let json = """
        [
          {
            "logId": "9",
            "createdAt": "2026-06-17T10:05:00",
            "user": { "username": "satrya" },
            "eventType": "LOGIN_SUCCESS",
            "message": "Login berhasil"
          }
        ]
        """

        let response = try JSONDecoder().decode(ActivityLogListResponse.self, from: Data(json.utf8))
        let log = try #require(response.logs.first)

        #expect(log.id == 9)
        #expect(log.username == "satrya")
        #expect(log.action == "LOGIN_SUCCESS")
        #expect(log.details == "Login berhasil")
    }

    @Test func cashierShiftSupportsShiftIdAndOpenStatus() throws {
        let json = """
        {
          "shiftId": 12,
          "status": "OPEN",
          "cashierName": "Budi",
          "openingCash": 100000
        }
        """

        let shift = try JSONDecoder().decode(CashierShiftResponse.self, from: Data(json.utf8))

        #expect(shift.id == 12)
        #expect(shift.isOpen)
    }

    @Test func sessionPersistsAndClearsCredentials() throws {
        let suiteName = "BrewLedgerTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let tokenStore = InMemoryTokenStore()
        let session = SessionManager(tokenStore: tokenStore, defaults: defaults)

        #expect(!session.isLoggedIn)

        try session.login(
            token: "test-token",
            role: "ROLE_MANAGEMENT",
            username: "manager"
        )

        #expect(session.isLoggedIn)
        #expect(session.normalizedRole == "MANAGEMENT")
        #expect(tokenStore.token == "test-token")
        #expect(defaults.string(forKey: "username") == "manager")

        session.logout()

        #expect(!session.isLoggedIn)
        #expect(tokenStore.token == nil)
        #expect(defaults.string(forKey: "user_role") == nil)
    }

    @Test func legacyUserDefaultsTokenIsMigrated() throws {
        let suiteName = "BrewLedgerTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set("legacy-token", forKey: "jwt_token")
        defaults.set("ROLE_ADMIN", forKey: "user_role")
        let tokenStore = InMemoryTokenStore()

        let session = SessionManager(tokenStore: tokenStore, defaults: defaults)

        #expect(session.isLoggedIn)
        #expect(tokenStore.token == "legacy-token")
        #expect(defaults.string(forKey: "jwt_token") == nil)
    }
}

private final class InMemoryTokenStore: TokenStoring {
    var token: String?

    func saveToken(_ token: String) throws {
        self.token = token
    }

    func getToken() -> String? {
        token
    }

    func clearToken() {
        token = nil
    }
}
