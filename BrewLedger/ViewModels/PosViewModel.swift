import Combine
import Foundation

struct PosCartItem: Identifiable {
    let product: PosProductResponse
    var quantity: Int

    var id: Int { product.id }
    var subtotal: Double { product.sellingPrice * Double(quantity) }
}

@MainActor
final class PosViewModel: ObservableObject {
    @Published var catalog: PosCatalogResponse?
    @Published var currentShift: CashierShiftResponse?
    @Published var tables: [CafeTableResponse] = []
    @Published var cart: [PosCartItem] = []
    @Published var recentTransactions: [TransactionResponse] = []
    @Published var kitchenOrders: [KitchenOrderResponse] = []
    @Published var stockMovements: [StockMovementResponse] = []
    @Published var isLoading = false
    @Published var isCheckingOut = false
    @Published var processingOrderID: Int?
    @Published var errorMessage: String?
    @Published var warningMessage: String?
    @Published var successMessage: String?
    @Published var stockHistoryMessage: String?
    @Published var kitchenOrderMessage: String?

    private var checkoutIdempotencyKey: String?

    var products: [PosProductResponse] { catalog?.products ?? [] }
    var subtotal: Double { cart.reduce(0) { $0 + $1.subtotal } }
    var tax: Double { subtotal * (catalog?.taxRate ?? 0) }
    var total: Double { subtotal + tax }
    var hasOpenShift: Bool { currentShift?.isOpen == true }
    var canStartCheckout: Bool { hasOpenShift }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        warningMessage = nil
        defer { isLoading = false }

        do {
            catalog = try await PosService.shared.catalog()
            reconcileCartWithLatestStock()
        } catch {
            errorMessage = error.localizedDescription
        }

        do {
            tables = try await OperationsService.shared.tables()
        } catch {
            warningMessage = "Daftar meja belum dapat dimuat. \(error.localizedDescription)"
        }

        do {
            currentShift = try await PosService.shared.currentShift()
        } catch APIError.noData {
            currentShift = nil
        } catch APIError.serverError(let statusCode, _) where statusCode == 404 {
            currentShift = nil
        } catch {
            currentShift = nil
            warningMessage = "Status shift kasir belum dapat diverifikasi. \(error.localizedDescription)"
        }
    }

    func add(_ product: PosProductResponse) {
        errorMessage = nil
        warningMessage = nil

        let currentQuantity = cart.first(where: { $0.id == product.id })?.quantity ?? 0
        let nextQuantity = currentQuantity + 1

        guard product.available,
              product.maximumOrderQuantity.map({ nextQuantity <= $0 }) ?? true else {
            errorMessage = "Stok bahan baku untuk produk \(product.name) tidak mencukupi. Silakan hubungi admin gudang."
            return
        }

        if let index = cart.firstIndex(where: { $0.id == product.id }) {
            cart[index].quantity = nextQuantity
        } else {
            cart.append(PosCartItem(product: product, quantity: 1))
        }
        checkoutIdempotencyKey = nil

        if let maximum = product.maximumOrderQuantity, maximum - nextQuantity <= 5 {
            warningMessage = "Stok bahan baku \(product.name) mulai menipis. Maksimal \(maximum) produk dapat dibuat dengan stok saat ini."
        }
    }

    func decrease(_ item: PosCartItem) {
        guard let index = cart.firstIndex(where: { $0.id == item.id }) else { return }
        if cart[index].quantity <= 1 {
            cart.remove(at: index)
        } else {
            cart[index].quantity -= 1
        }
        checkoutIdempotencyKey = nil
    }

    func remove(_ item: PosCartItem) {
        cart.removeAll { $0.id == item.id }
        checkoutIdempotencyKey = nil
    }

    func checkout(
        transactionType: String,
        paymentMethod: String,
        customerName: String,
        tableNumber: String,
        cashReceived: Double?,
        notes: String,
        discountAmount: Double,
        discountNotes: String
    ) async -> TransactionResponse? {
        let normalizedTransactionType = transactionType.uppercased()
        let normalizedPaymentMethod = paymentMethod.uppercased()
        let cleanTableNumber = tableNumber.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cart.isEmpty else {
            errorMessage = "Keranjang masih kosong."
            return nil
        }
        guard hasOpenShift else {
            errorMessage = "Shift kasir belum dibuka. Buka shift terlebih dahulu sebelum melakukan transaksi."
            return nil
        }
        if normalizedTransactionType == "DINE_IN",
           cleanTableNumber.isEmpty {
            errorMessage = "Silakan pilih meja untuk transaksi Dine In."
            return nil
        }
        let payableTotal = max(0, total - discountAmount)
        if normalizedPaymentMethod == "CASH" {
            guard let cashReceived else {
                errorMessage = "Uang diterima wajib diisi."
                return nil
            }
            guard cashReceived >= payableTotal else {
                errorMessage = "Uang diterima belum mencukupi."
                return nil
            }
        }

        let checkoutItems = cart.filter { $0.quantity > 0 }
        guard !checkoutItems.isEmpty else {
            errorMessage = "Quantity produk belum valid."
            return nil
        }

        isCheckingOut = true
        errorMessage = nil
        warningMessage = nil
        successMessage = nil
        defer { isCheckingOut = false }

        do {
            let idempotencyKey = checkoutIdempotencyKey ?? "TX-\(UUID().uuidString)"
            checkoutIdempotencyKey = idempotencyKey

            let transaction = try await PosService.shared.checkout(
                PosCheckoutRequest(
                    transactionType: normalizedTransactionType,
                    paymentMethod: normalizedPaymentMethod,
                    notes: notes.nilIfBlank,
                    discountAmount: max(0, discountAmount),
                    discountNotes: discountNotes.nilIfBlank ?? "",
                    customerName: customerName.nilIfBlank,
                    tableNumber: normalizedTransactionType == "DINE_IN" ? cleanTableNumber.nilIfBlank : nil,
                    cashReceived: normalizedPaymentMethod == "CASH" ? cashReceived : nil,
                    items: checkoutItems.map {
                        PosCheckoutItemRequest(
                            productId: $0.product.id,
                            quantity: $0.quantity,
                            notes: ""
                        )
                    }
                ),
                idempotencyKey: idempotencyKey
            )
            cart.removeAll()
            checkoutIdempotencyKey = nil
            remember(transaction)
            successMessage = "Transaksi \(transaction.displayNumber) berhasil. Stok bahan baku telah otomatis dikurangi oleh backend."
            if normalizedTransactionType == "DINE_IN",
               let table = tables.first(where: { $0.number == cleanTableNumber }) {
                do {
                    try await OperationsService.shared.updateTableStatus(id: table.id, status: .occupied)
                } catch {
                    warningMessage = "Transaksi berhasil, tetapi status meja belum dapat diperbarui: \(error.localizedDescription)"
                }
            }
            NotificationCenter.default.post(name: .transactionsChanged, object: nil)
            await load()
            await loadKitchenOrders()
            await loadStockMovements()
            return transaction
        } catch {
            let message = error.localizedDescription
            errorMessage = message.localizedCaseInsensitiveContains("stok")
                ? "\(message) Silakan hubungi admin gudang."
                : message
            await load()
            return nil
        }
    }

    func loadStockMovements() async {
        do {
            stockMovements = try await PosService.shared.stockMovements()
            stockHistoryMessage = nil
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            stockHistoryMessage = "Riwayat pergerakan stok tersedia di backend, tetapi aksesnya saat ini dibatasi untuk Manajemen dan Gudang."
        } catch {
            stockHistoryMessage = "Riwayat pergerakan stok belum dapat dimuat."
        }
    }

    func loadKitchenOrders() async {
        do {
            kitchenOrders = try await OperationsService.shared.kitchenOrders()
            kitchenOrderMessage = nil
        } catch APIError.serverError(let statusCode, _) where statusCode == 403 {
            kitchenOrderMessage = "Order dapur sudah dibuat backend, tetapi akses daftar order untuk Kasir masih dibatasi."
        } catch APIError.serverError(let statusCode, _) where statusCode == 404 {
            kitchenOrderMessage = "Endpoint order dapur belum tersedia di backend."
        } catch {
            kitchenOrderMessage = "Order dapur belum dapat dimuat. \(error.localizedDescription)"
        }
    }

    func markOrderServed(_ order: KitchenOrderResponse) async {
        processingOrderID = order.id
        errorMessage = nil
        successMessage = nil
        defer { processingOrderID = nil }

        do {
            let updated = try await OperationsService.shared.updateKitchenOrderStatus(
                id: order.id,
                status: "SERVED"
            )
            replace(updated)
            successMessage = "Order \(updated.displayNumber) berhasil dikonfirmasi selesai."
            NotificationCenter.default.post(name: .transactionsChanged, object: nil)
        } catch {
            errorMessage = "Status order belum dapat diperbarui. \(error.localizedDescription)"
        }
    }

    private func reconcileCartWithLatestStock() {
        cart = cart.compactMap { item in
            guard let latest = products.first(where: { $0.id == item.id }), latest.available else {
                return nil
            }
            let quantity = min(item.quantity, latest.maximumOrderQuantity ?? item.quantity)
            return quantity > 0 ? PosCartItem(product: latest, quantity: quantity) : nil
        }
    }

    private func remember(_ transaction: TransactionResponse) {
        recentTransactions.removeAll { $0.id == transaction.id }
        recentTransactions.insert(transaction, at: 0)
        recentTransactions = Array(recentTransactions.prefix(20))
    }

    private func replace(_ order: KitchenOrderResponse) {
        if let index = kitchenOrders.firstIndex(where: { $0.id == order.id }) {
            kitchenOrders[index] = order
        } else {
            kitchenOrders.insert(order, at: 0)
        }
    }
}

@MainActor
final class ContactWarehouseViewModel: ObservableObject {
    @Published var onlineWarehouseUsers: [UserResponse] = []
    @Published var hasWarehouseUsers = false
    @Published var isLoading = false
    @Published var errorMessage: String?

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let users = try await UserService.shared.getOnlineUsers(role: "GUDANG")
            hasWarehouseUsers = !users.isEmpty
            onlineWarehouseUsers = users
                .sorted { $0.fullName.localizedStandardCompare($1.fullName) == .orderedAscending }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    static func whatsappURL(for phoneNumber: String?) -> URL? {
        guard var number = phoneNumber?.filter(\.isNumber),
              !number.isEmpty else {
            return nil
        }

        if number.hasPrefix("0") {
            number.removeFirst()
            number = "62" + number
        }

        guard number.hasPrefix("62") else { return nil }
        return URL(string: "https://wa.me/\(number)")
    }
}

private extension String {
    var nilIfBlank: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
