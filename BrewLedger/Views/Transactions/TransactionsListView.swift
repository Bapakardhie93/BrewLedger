import SwiftUI

struct TransactionsListView: View {
    @StateObject private var viewModel = TransactionViewModel()
    @State private var searchText = ""
    @State private var showingDetail = false
    @StateObject private var activeUserViewModel = ActiveUserViewModel()
    @State private var showingUserDetail = false

    private var filteredTransactions: [TransactionResponse] {
        viewModel.transactions.filter { transaction in
            searchText.isEmpty
                || transaction.displayNumber.localizedCaseInsensitiveContains(searchText)
                || (transaction.cashierName?.localizedCaseInsensitiveContains(searchText) ?? false)
                || (transaction.paymentMethod?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        ModernPage(
            title: "Monitor Orderan",
            subtitle: "Pantau seluruh transaksi dan rincian pembayaran"
        ) {
            HStack {
                ActiveUserProfileView(
                    user: activeUserViewModel.currentUser,
                    isLoading: activeUserViewModel.isLoading
                ) {
                    showingUserDetail = true
                }
                Button {
                    Task { await viewModel.load() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
            }
        } content: {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 205), spacing: 14)],
                spacing: 14
            ) {
                StatTile(
                    title: "Total Transaksi",
                    value: "\(viewModel.transactions.count)",
                    icon: "receipt.fill",
                    tint: .blue
                )
                StatTile(
                    title: "Nilai Transaksi",
                    value: viewModel.transactions.reduce(0) { $0 + $1.total }.idr,
                    icon: "banknote.fill",
                    tint: .green
                )
                StatTile(
                    title: "Rata-rata Order",
                    value: averageOrder.idr,
                    icon: "chart.line.uptrend.xyaxis",
                    tint: AppTheme.orange
                )
            }

            ModernCard {
                SearchField(
                    prompt: "Cari nomor transaksi, kasir, atau pembayaran",
                    text: $searchText
                )
            }

            content
        }
        .task {
            async let transactions: Void = viewModel.load()
            async let profile: Void = activeUserViewModel.load()
            _ = await (transactions, profile)
        }
        .onReceive(NotificationCenter.default.publisher(for: .transactionsChanged)) { _ in
            Task { await viewModel.load() }
        }
        .sheet(isPresented: $showingUserDetail) {
            if let user = activeUserViewModel.currentUser {
                UserDetailSheet(userID: user.id, fallback: user)
            }
        }
        .sheet(isPresented: $showingDetail) {
            if let transaction = viewModel.selectedTransaction {
                TransactionDetailView(transaction: transaction, viewModel: viewModel)
            } else {
                ProgressView("Memuat detail...")
                    .frame(width: 500, height: 300)
            }
        }
    }

    private var averageOrder: Double {
        guard !viewModel.transactions.isEmpty else { return 0 }
        return viewModel.transactions.reduce(0) { $0 + $1.total }
            / Double(viewModel.transactions.count)
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.transactions.isEmpty {
            LoadingCard(text: "Memuat transaksi...")
        } else if let error = viewModel.errorMessage, viewModel.transactions.isEmpty {
            ErrorCard(message: error) { Task { await viewModel.load() } }
        } else if filteredTransactions.isEmpty {
            EmptyCard(
                title: "Transaksi tidak ditemukan",
                message: "Tidak ada transaksi yang cocok dengan pencarian.",
                icon: "receipt"
            )
        } else {
            ModernCard(
                title: "Daftar Transaksi",
                subtitle: "\(filteredTransactions.count) order ditampilkan"
            ) {
                VStack(spacing: 0) {
                    TransactionListHeader()
                    Divider()
                    ForEach(filteredTransactions) { transaction in
                        Button {
                            showingDetail = true
                            Task { await viewModel.loadDetail(id: transaction.id) }
                        } label: {
                            TransactionListRow(transaction: transaction)
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
            }
        }
    }
}

private struct TransactionListHeader: View {
    var body: some View {
        HStack(spacing: 12) {
            Text("Transaksi").frame(maxWidth: .infinity, alignment: .leading)
            Text("Tipe").frame(width: 100, alignment: .leading)
            Text("Pembayaran").frame(width: 100, alignment: .leading)
            Text("Total").frame(width: 120, alignment: .trailing)
            Text("Status").frame(width: 80)
            Image(systemName: "chevron.right").frame(width: 18)
        }
        .font(.caption2.bold())
        .foregroundStyle(.secondary)
        .padding(.vertical, 8)
    }
}

private struct TransactionListRow: View {
    let transaction: TransactionResponse

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(transaction.displayNumber)
                    .font(.caption.monospaced().weight(.semibold))
                Text(transaction.transactionDate?.apiDisplayDate ?? "\(transaction.items.count) item")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(transaction.transactionType?.replacingOccurrences(of: "_", with: " ") ?? "-")
                .font(.caption)
                .frame(width: 100, alignment: .leading)
            Text(transaction.paymentMethod ?? "-")
                .font(.caption)
                .frame(width: 100, alignment: .leading)
            Text(transaction.total.idr)
                .font(.subheadline.bold())
                .frame(width: 120, alignment: .trailing)
            StatusPill(
                text: transaction.status ?? "PAID",
                color: (transaction.status == "CANCELLED") ? .red : .green
            )
            .frame(width: 80)
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 18)
        }
        .contentShape(Rectangle())
        .padding(.vertical, 12)
    }
}

private struct TransactionDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var session: SessionManager
    let transaction: TransactionResponse
    @ObservedObject var viewModel: TransactionViewModel

    @State private var showingVoidConfirm = false
    @State private var isVoiding = false
    @State private var voidError: String? = nil

    private var canVoid: Bool {
        let normalizedRole = session.role.replacingOccurrences(of: "ROLE_", with: "")
        return (normalizedRole == "ADMIN" || normalizedRole == "MANAGEMENT") && transaction.status != "CANCELLED"
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Detail Transaksi").font(.title2.bold())
                    Text(transaction.displayNumber)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(
                    text: transaction.status ?? "PAID",
                    color: (transaction.status == "CANCELLED") ? .red : .green
                )
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill").font(.title2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            .padding(24)
            Divider()

            ScrollView {
                VStack(spacing: 18) {
                    if let voidError {
                        Text(voidError)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    LazyVGrid(
                        columns: [GridItem(.flexible()), GridItem(.flexible())],
                        spacing: 12
                    ) {
                        DetailTile(title: "Subtotal", value: transaction.subtotal.idr)
                        DetailTile(title: "Pajak", value: transaction.tax.idr)
                        DetailTile(title: "Pembayaran", value: transaction.paymentMethod ?? "-")
                        DetailTile(title: "Tipe Order", value: transaction.transactionType ?? "-")
                    }

                    ModernCard(title: "Item Pesanan") {
                        VStack(spacing: 0) {
                            ForEach(transaction.items) { item in
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.productName).font(.subheadline.weight(.medium))
                                        Text("\(item.quantity) × \(item.unitPrice.idr)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(item.subtotal.idr).font(.subheadline.bold())
                                }
                                .padding(.vertical, 10)
                                Divider()
                            }
                        }
                    }

                    HStack {
                        Text("Total Pembayaran").font(.headline)
                        Spacer()
                        Text(transaction.total.idr)
                            .font(.system(size: 25, weight: .bold))
                            .foregroundStyle(AppTheme.orange)
                    }

                    if canVoid {
                        Button {
                            showingVoidConfirm = true
                        } label: {
                            HStack {
                                if isVoiding {
                                    ProgressView().controlSize(.small)
                                } else {
                                    Image(systemName: "trash")
                                    Text("Void Transaksi")
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(Color.red)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                        .disabled(isVoiding)
                    }
                }
                .padding(24)
            }
        }
        .frame(width: 620, height: 640)
        .alert("Konfirmasi Void Transaksi", isPresented: $showingVoidConfirm) {
            Button("Batal", role: .cancel) { }
            Button("Ya, Batalkan Transaksi", role: .destructive) {
                Task {
                    isVoiding = true
                    voidError = nil
                    do {
                        try await viewModel.void(id: transaction.id)
                    } catch {
                        voidError = error.localizedDescription
                    }
                    isVoiding = false
                }
            }
        } message: {
            Text("Apakah Anda yakin ingin membatalkan transaksi ini? Stok bahan baku akan dikembalikan dan status transaksi akan menjadi CANCELLED.")
        }
    }
}

private struct DetailTile: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 11))
    }
}
