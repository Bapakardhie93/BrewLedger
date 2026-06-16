import SwiftUI

struct CashierView: View {
    @StateObject private var viewModel = PosViewModel()
    @StateObject private var activeUserViewModel = ActiveUserViewModel()
    @State private var searchText = ""
    @State private var showingCheckout = false
    @State private var showingSuccess = false
    @State private var showingUserDetail = false

    private var filteredProducts: [PosProductResponse] {
        viewModel.products.filter {
            searchText.isEmpty
                || $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.code.localizedCaseInsensitiveContains(searchText)
                || $0.categoryName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ModernPage(
            title: "Kasir / POS",
            subtitle: "Ketersediaan produk diperbarui dari stok bahan baku backend"
        ) {
            HStack {
                ActiveUserProfileView(
                    user: activeUserViewModel.currentUser,
                    isLoading: activeUserViewModel.isLoading,
                    errorMessage: activeUserViewModel.errorMessage
                ) {
                    showingUserDetail = true
                }
                Button {
                    Task { await viewModel.load() }
                } label: {
                    Label("Refresh Stok", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
            }
        } content: {
            ActiveWarehouseUserView()

            if let error = viewModel.errorMessage {
                StockWarningView(message: error, severity: .error)
            }
            if let warning = viewModel.warningMessage {
                StockWarningView(message: warning, severity: .warning)
            }
            CashierShiftStatusView(
                shift: viewModel.currentShift
            )

            HStack(alignment: .top, spacing: 18) {
                VStack(spacing: 16) {
                    ModernCard {
                        SearchField(
                            prompt: "Cari produk, kode, atau kategori",
                            text: $searchText
                        )
                    }

                    productContent
                }
                .frame(maxWidth: .infinity)

                CartView(viewModel: viewModel) {
                    showingCheckout = true
                }
                .frame(width: 360)
            }

            StockMovementView(
                movements: viewModel.stockMovements,
                message: viewModel.stockHistoryMessage
            )

            CashierOrderHistoryView(viewModel: viewModel)
        }
        .task {
            async let catalog: Void = viewModel.load()
            async let movements: Void = viewModel.loadStockMovements()
            async let orders: Void = viewModel.loadKitchenOrders()
            async let user: Void = activeUserViewModel.load()
            _ = await (catalog, movements, orders, user)
        }
        .onReceive(NotificationCenter.default.publisher(for: .transactionsChanged)) { _ in
            Task { await viewModel.loadKitchenOrders() }
        }
        .sheet(isPresented: $showingCheckout) {
            CheckoutView(viewModel: viewModel) {
                showingCheckout = false
                showingSuccess = true
            }
        }
        .alert("Transaksi Berhasil", isPresented: $showingSuccess) {
            Button("Selesai") { }
        } message: {
            Text(viewModel.successMessage ?? "Transaksi berhasil.")
        }
        .sheet(isPresented: $showingUserDetail) {
            if let user = activeUserViewModel.currentUser {
                UserDetailSheet(userID: user.id, fallback: user)
            }
        }
    }

    @ViewBuilder
    private var productContent: some View {
        if viewModel.isLoading && viewModel.products.isEmpty {
            LoadingCard(text: "Memuat katalog dan status stok...")
        } else if filteredProducts.isEmpty {
            EmptyCard(
                title: "Produk tidak ditemukan",
                message: "Coba kata kunci lain atau refresh stok.",
                icon: "cup.and.saucer"
            )
        } else {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 220, maximum: 310), spacing: 14)],
                spacing: 14
            ) {
                ForEach(filteredProducts) { product in
                    CashierProductCard(
                        product: product,
                        cartQuantity: viewModel.cart.first(where: { $0.id == product.id })?.quantity ?? 0
                    ) {
                        viewModel.add(product)
                    }
                }
            }
        }
    }
}

private struct CashierOrderHistoryView: View {
    @ObservedObject var viewModel: PosViewModel
    @State private var selectedTransaction: TransactionResponse?
    @State private var selectedOrder: KitchenOrderResponse?

    var body: some View {
        ModernCard(
            title: "Order Aktif & Riwayat Kasir",
            subtitle: "\(viewModel.kitchenOrders.count) order dapur, \(viewModel.recentTransactions.count) transaksi sesi ini"
        ) {
            if let message = viewModel.kitchenOrderMessage,
               viewModel.kitchenOrders.isEmpty,
               viewModel.recentTransactions.isEmpty {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if viewModel.kitchenOrders.isEmpty && viewModel.recentTransactions.isEmpty {
                VStack(spacing: 9) {
                    Image(systemName: "receipt")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("Belum ada transaksi kasir pada sesi ini.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 130)
            } else {
                VStack(spacing: 0) {
                    ForEach(viewModel.kitchenOrders) { order in
                        KitchenOrderRow(
                            order: order,
                            isProcessing: viewModel.processingOrderID == order.id,
                            detail: { selectedOrder = order },
                            markServed: { Task { await viewModel.markOrderServed(order) } }
                        )
                        Divider()
                    }

                    ForEach(viewModel.recentTransactions) { transaction in
                        CashierTransactionRow(
                            transaction: transaction,
                            detail: { selectedTransaction = transaction }
                        )
                        Divider()
                    }
                }
            }
        }
        .sheet(item: $selectedTransaction) { transaction in
            CashierTransactionDetailView(transaction: transaction)
        }
        .sheet(item: $selectedOrder) { order in
            KitchenOrderDetailView(order: order)
        }
    }
}

private struct KitchenOrderRow: View {
    let order: KitchenOrderResponse
    let isProcessing: Bool
    let detail: () -> Void
    let markServed: () -> Void

    private var canMarkServed: Bool {
        ["READY", "PREPARING", "WAITING"].contains(order.status.uppercased())
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(order.displayNumber).font(.subheadline.bold())
                Text(summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !order.items.isEmpty {
                    Text(order.items.map { "\($0.quantity)x \($0.productName)" }.joined(separator: ", "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer()
            StatusPill(text: order.status, color: statusColor)
            Button {
                detail()
            } label: {
                Label("Detail", systemImage: "doc.text.magnifyingglass")
            }
            .buttonStyle(.bordered)
            if canMarkServed {
                Button {
                    markServed()
                } label: {
                    if isProcessing {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Selesai", systemImage: "checkmark.seal")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(isProcessing)
            }
        }
        .padding(.vertical, 10)
    }

    private var summary: String {
        [
            order.tableNumber.map { "Meja \($0)" },
            order.displayDate?.apiDisplayDate,
            order.paymentMethod,
            order.total?.idr
        ]
        .compactMap { $0 }
        .joined(separator: " • ")
    }

    private var statusColor: Color {
        switch order.status.uppercased() {
        case "SERVED", "COMPLETED": return .green
        case "READY": return .mint
        case "PREPARING": return .blue
        case "CANCELLED": return .red
        default: return .orange
        }
    }
}

private struct CashierTransactionRow: View {
    let transaction: TransactionResponse
    let detail: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(transaction.displayNumber).font(.subheadline.bold())
                Text(summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(transaction.items.map { "\($0.quantity)x \($0.productName)" }.joined(separator: ", "))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            StatusPill(text: transaction.status ?? "PAID", color: .green)
            Button {
                detail()
            } label: {
                Label("Detail", systemImage: "doc.text.magnifyingglass")
            }
            .buttonStyle(.bordered)
        }
        .padding(.vertical, 10)
    }

    private var summary: String {
        [
            transaction.transactionDate?.apiDisplayDate,
            transaction.transactionType,
            transaction.paymentMethod,
            transaction.total.idr
        ]
        .compactMap { $0 }
        .joined(separator: " • ")
    }
}

private struct CashierTransactionDetailView: View {
    let transaction: TransactionResponse

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(title: "Detail Transaksi", subtitle: transaction.displayNumber)
            Divider()
            Form {
                LabeledContent("Total", value: transaction.total.idr)
                LabeledContent("Metode pembayaran", value: transaction.paymentMethod ?? "-")
                LabeledContent("Tipe transaksi", value: transaction.transactionType ?? "-")
                LabeledContent("Kasir", value: transaction.cashierName ?? "-")
                LabeledContent("Pelanggan", value: transaction.customerName ?? "-")
                LabeledContent("Waktu", value: transaction.transactionDate?.apiDisplayDate ?? "-")
                LabeledContent("Status", value: transaction.status ?? "-")
                Section("Produk") {
                    ForEach(transaction.items) { item in
                        LabeledContent(
                            "\(item.quantity)x \(item.productName)",
                            value: item.subtotal.idr
                        )
                    }
                }
            }
            .formStyle(.grouped)
            .padding(10)
        }
        .frame(width: 540, height: 560)
    }
}

private struct KitchenOrderDetailView: View {
    let order: KitchenOrderResponse

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(title: "Detail Order", subtitle: order.displayNumber)
            Divider()
            Form {
                LabeledContent("Status", value: order.status)
                LabeledContent("Nomor meja", value: order.tableNumber ?? "-")
                LabeledContent("Transaksi", value: order.transactionNumber ?? order.invoiceNumber ?? "-")
                LabeledContent("Kasir", value: order.cashierName ?? "-")
                LabeledContent("Pelanggan", value: order.customerName ?? "-")
                LabeledContent("Waktu", value: order.displayDate?.apiDisplayDate ?? "-")
                LabeledContent("Total", value: order.total?.idr ?? "-")
                Section("Produk") {
                    ForEach(order.items) { item in
                        LabeledContent(
                            "\(item.quantity)x \(item.productName)",
                            value: item.notes ?? "-"
                        )
                    }
                }
            }
            .formStyle(.grouped)
            .padding(10)
        }
        .frame(width: 540, height: 560)
    }
}

private struct CashierProductCard: View {
    let product: PosProductResponse
    let cartQuantity: Int
    let add: () -> Void

    private var reachedLimit: Bool {
        guard let maximum = product.maximumOrderQuantity else { return false }
        return cartQuantity >= maximum
    }

    var body: some View {
        ModernCard {
            HStack {
                Image(systemName: "cup.and.saucer.fill")
                    .foregroundStyle(AppTheme.orange)
                    .frame(width: 40, height: 40)
                    .background(AppTheme.orange.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 11))
                Spacer()
                StatusPill(
                    text: product.stockStatus.title,
                    color: stockColor
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(product.name).font(.headline)
                Text("\(product.code) • \(product.categoryName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Text(product.sellingPrice.idr).font(.title3.bold())
                Spacer()
                if let maximum = product.maximumOrderQuantity {
                    Text("Maks. \(maximum)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Button(action: add) {
                Label(
                    product.available && !reachedLimit ? "Tambah" : "Stok Tidak Cukup",
                    systemImage: product.available && !reachedLimit ? "cart.badge.plus" : "xmark.circle"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(product.available && !reachedLimit ? AppTheme.orange : .gray)
        }
        .opacity(product.available ? 1 : 0.65)
    }

    private var stockColor: Color {
        switch product.stockStatus {
        case .safe: return .green
        case .low: return .orange
        case .unavailable: return .red
        }
    }
}

struct CartView: View {
    @ObservedObject var viewModel: PosViewModel
    let checkout: () -> Void

    var body: some View {
        ModernCard(title: "Keranjang", subtitle: "\(viewModel.cart.count) jenis produk") {
            if viewModel.cart.isEmpty {
                VStack(spacing: 9) {
                    Image(systemName: "cart")
                        .font(.title)
                        .foregroundStyle(.secondary)
                    Text("Keranjang masih kosong")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 150)
            } else {
                VStack(spacing: 0) {
                    ForEach(viewModel.cart) { item in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.product.name).font(.subheadline.bold())
                                Text(item.subtotal.idr)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button { viewModel.decrease(item) } label: {
                                Image(systemName: "minus.circle")
                            }
                            .buttonStyle(.borderless)
                            Text("\(item.quantity)").frame(width: 24)
                            Button { viewModel.add(item.product) } label: {
                                Image(systemName: "plus.circle")
                            }
                            .buttonStyle(.borderless)
                            Button { viewModel.remove(item) } label: {
                                Image(systemName: "trash").foregroundStyle(.red)
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(.vertical, 10)
                        Divider()
                    }
                }
            }

            VStack(spacing: 7) {
                cartTotal("Subtotal", viewModel.subtotal)
                cartTotal("Pajak", viewModel.tax)
                Divider()
                cartTotal("Total", viewModel.total, emphasized: true)
            }

            Button {
                if viewModel.canStartCheckout {
                    checkout()
                } else {
                    viewModel.errorMessage = "Shift kasir belum dibuka. Minta Manajemen mengaktifkan shift terlebih dahulu."
                }
            } label: {
                Label("Lanjut Pembayaran", systemImage: "creditcard.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.orange)
            .disabled(viewModel.cart.isEmpty || !viewModel.canStartCheckout)
            .help(
                viewModel.canStartCheckout
                    ? "Lanjutkan ke pembayaran"
                    : "Shift kasir belum dibuka"
            )
        }
    }

    private func cartTotal(_ title: String, _ value: Double, emphasized: Bool = false) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value.idr).fontWeight(emphasized ? .bold : .regular)
        }
        .font(emphasized ? .headline : .caption)
    }
}

struct CheckoutView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: PosViewModel
    let completed: () -> Void

    @State private var transactionType = "TAKE_AWAY"
    @State private var paymentMethod = "CASH"
    @State private var customerName = ""
    @State private var tableNumber = ""
    @State private var cashReceived: Double?
    @State private var notes = ""
    @State private var discountAmount: Double?
    @State private var discountNotes = ""

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(title: "Checkout", subtitle: "Backend akan memvalidasi dan mengurangi stok")
            Divider()
            Form {
                if let error = viewModel.errorMessage {
                    Text(error).foregroundStyle(.red)
                }
                if !viewModel.hasOpenShift {
                    Text("Shift kasir belum dibuka. Backend akan menolak checkout sampai shift aktif.")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
                Picker("Tipe transaksi", selection: $transactionType) {
                    Text("Take Away").tag("TAKE_AWAY")
                    Text("Dine In").tag("DINE_IN")
                }
                Picker("Metode pembayaran", selection: $paymentMethod) {
                    ForEach(viewModel.catalog?.paymentMethods ?? ["CASH", "QRIS", "CARD"], id: \.self) {
                        Text($0).tag($0)
                    }
                }
                TextField("Nama pelanggan (opsional)", text: $customerName)
                if transactionType == "DINE_IN" {
                    TableSelectionView(
                        tables: viewModel.tables,
                        selectedTableNumber: $tableNumber
                    )
                    if tableNumber.isEmpty {
                        Text("Silakan pilih meja terlebih dahulu.")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                TextField("Catatan pesanan (opsional)", text: $notes)
                RupiahTextField(
                    title: "Diskon (opsional)",
                    value: $discountAmount
                )
                TextField("Catatan diskon (opsional)", text: $discountNotes)
                if paymentMethod == "CASH" {
                    RupiahTextField(
                        title: "Uang diterima",
                        value: $cashReceived
                    )
                    if cashReceived == nil {
                        Text("Uang diterima wajib diisi.")
                            .font(.caption)
                            .foregroundStyle(.red)
                    } else if (cashReceived ?? 0) < payableTotal {
                        Text("Uang diterima belum mencukupi.")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    LabeledContent("Kembalian", value: change.idr)
                }
                LabeledContent("Subtotal + Pajak", value: viewModel.total.idr)
                LabeledContent("Diskon", value: effectiveDiscount.idr)
                LabeledContent("Total", value: payableTotal.idr)
            }
            .formStyle(.grouped)
            .padding(10)
            Divider()
            HStack {
                Button("Batal") { dismiss() }
                Spacer()
                Button {
                    Task {
                        let result = await viewModel.checkout(
                            transactionType: transactionType,
                            paymentMethod: paymentMethod,
                            customerName: customerName,
                            tableNumber: tableNumber,
                            cashReceived: cashReceived,
                            notes: notes,
                            discountAmount: effectiveDiscount,
                            discountNotes: discountNotes
                        )
                        if result != nil { completed() }
                    }
                } label: {
                    if viewModel.isCheckingOut {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Bayar \(payableTotal.idr)")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.orange)
                .disabled(!isValid || viewModel.isCheckingOut)
            }
            .padding(20)
        }
        .frame(width: 540, height: 560)
    }

    private var isValid: Bool {
        guard viewModel.hasOpenShift else { return false }
        guard !viewModel.cart.isEmpty else { return false }
        if transactionType == "DINE_IN",
           tableNumber.trimmingCharacters(in: .whitespaces).isEmpty {
            return false
        }
        if paymentMethod == "CASH" {
            return (cashReceived ?? 0) >= payableTotal
        }
        return true
    }

    private var change: Double {
        max(0, (cashReceived ?? 0) - payableTotal)
    }

    private var effectiveDiscount: Double {
        min(max(0, discountAmount ?? 0), viewModel.total)
    }

    private var payableTotal: Double {
        max(0, viewModel.total - effectiveDiscount)
    }
}

private struct CashierShiftStatusView: View {
    let shift: CashierShiftResponse?

    var body: some View {
        ModernCard {
            HStack {
                Image(systemName: shift?.isOpen == true ? "clock.badge.checkmark.fill" : "clock.badge.xmark.fill")
                    .foregroundStyle(shift?.isOpen == true ? Color.green : Color.red)
                VStack(alignment: .leading, spacing: 3) {
                    Text(shift?.isOpen == true ? "Shift Kasir OPEN" : "Shift Kasir Belum Dibuka")
                        .font(.subheadline.bold())
                    Text(
                        shift?.isOpen == true
                            ? "Checkout diizinkan untuk shift aktif."
                            : "Menunggu Manajemen membuka shift sebelum transaksi dapat diproses."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                if shift?.isOpen == true {
                    if let openedAt = shift?.openedAt {
                        Text(openedAt.apiDisplayDate)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("Menunggu Manajemen membuka shift")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                }
            }
        }
    }
}

struct TableSelectionView: View {
    let tables: [CafeTableResponse]
    @Binding var selectedTableNumber: String

    private var selectableTables: [CafeTableResponse] {
        tables.filter { $0.status == .available || $0.number == selectedTableNumber }
    }

    var body: some View {
        Picker("Meja", selection: $selectedTableNumber) {
            Text("Pilih meja").tag("")
            ForEach(selectableTables) { table in
                Text("Meja \(table.number) • \(table.location) • \(table.capacity) orang")
                    .tag(table.number)
            }
        }
    }
}

struct RupiahTextField: View {
    let title: String
    @Binding var value: Double?
    @State private var text = ""

    var body: some View {
        TextField(title, text: $text)
            .onAppear { synchronizeText() }
            .onChange(of: text) { _, newValue in
                let digits = newValue.filter(\.isNumber)
                let numericValue = Double(digits)
                value = numericValue

                let formatted = numericValue.map(Self.format) ?? ""
                if text != formatted {
                    text = formatted
                }
            }
            .onChange(of: value) { _, _ in
                synchronizeText()
            }
    }

    private func synchronizeText() {
        let formatted = value.map(Self.format) ?? ""
        if text != formatted {
            text = formatted
        }
    }

    private nonisolated static func format(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        formatter.decimalSeparator = ","
        formatter.maximumFractionDigits = 0
        return "Rp" + (formatter.string(from: NSNumber(value: value)) ?? "0")
    }
}

enum StockWarningSeverity {
    case warning
    case error
}

struct StockWarningView: View {
    let message: String
    let severity: StockWarningSeverity

    var body: some View {
        HStack(spacing: 11) {
            Image(systemName: severity == .error ? "xmark.octagon.fill" : "exclamationmark.triangle.fill")
            Text(message).font(.subheadline)
            Spacer()
        }
        .foregroundStyle(severity == .error ? Color.red : Color.orange)
        .padding(14)
        .background((severity == .error ? Color.red : Color.orange).opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct ActiveWarehouseUserView: View {
    @StateObject private var viewModel = ContactWarehouseViewModel()

    var body: some View {
        ModernCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "shippingbox.fill")
                        .foregroundStyle(.blue)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Kontak Gudang").font(.subheadline.bold())
                        Text(statusText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if viewModel.isLoading {
                        ProgressView().controlSize(.small)
                    } else {
                        Button {
                            Task { await viewModel.load() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }
                        .buttonStyle(.bordered)
                        .help("Refresh kontak gudang")
                    }
                }

                if !viewModel.onlineWarehouseUsers.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(viewModel.onlineWarehouseUsers) { user in
                            WarehouseContactRow(user: user)
                        }
                    }
                }
            }
        }
        .task { await viewModel.load() }
    }

    private var statusText: String {
        if let error = viewModel.errorMessage {
            return error
        }
        if viewModel.onlineWarehouseUsers.contains(where: { ContactWarehouseViewModel.whatsappURL(for: $0.phoneNumber) != nil }) {
            return "User Gudang online tersedia."
        }
        if viewModel.onlineWarehouseUsers.isEmpty {
            return viewModel.hasWarehouseUsers
                ? "Belum ada user Gudang yang online."
                : "Belum ada user Gudang yang online."
        }
        return "Nomor WhatsApp Gudang belum tersedia."
    }
}

struct ContactWarehouseButton: View {
    @Environment(\.openURL) private var openURL
    let phoneNumber: String?

    var body: some View {
        Button {
            if let url = ContactWarehouseViewModel.whatsappURL(for: phoneNumber) {
                openURL(url)
            }
        } label: {
            Label("Hubungi Gudang", systemImage: "message.fill")
        }
        .buttonStyle(.bordered)
        .disabled(ContactWarehouseViewModel.whatsappURL(for: phoneNumber) == nil)
        .help(ContactWarehouseViewModel.whatsappURL(for: phoneNumber) == nil ? "Nomor WhatsApp Gudang belum tersedia" : "Buka WhatsApp")
    }
}

private struct WarehouseContactRow: View {
    let user: UserResponse

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(user.fullName).font(.subheadline.bold())
                Text("@\(user.username) • \(user.phoneNumber ?? "Nomor WhatsApp Gudang belum tersedia.")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            StatusPill(text: "Online", color: .green)
            ContactWarehouseButton(phoneNumber: user.phoneNumber)
        }
        .padding(10)
        .background(Color.primary.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct StockMovementView: View {
    let movements: [StockMovementResponse]
    let message: String?

    var body: some View {
        ModernCard(title: "Pergerakan Stok Terbaru") {
            if let message {
                Text(message).font(.caption).foregroundStyle(.secondary)
            } else if movements.isEmpty {
                Text("Belum ada pergerakan stok.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(movements.prefix(8)) { movement in
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(movement.ingredientName).font(.subheadline.bold())
                                Text(movement.referenceNumber ?? movement.movementType)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(movement.stockBefore.tidyNumber) → \(movement.stockAfter.tidyNumber)")
                                .font(.caption.monospaced())
                            Text(movement.movementDate.apiDisplayDate)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .frame(width: 140, alignment: .trailing)
                        }
                        .padding(.vertical, 9)
                        Divider()
                    }
                }
            }
        }
    }
}
