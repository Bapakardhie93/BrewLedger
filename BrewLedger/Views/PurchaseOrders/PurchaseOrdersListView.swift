import SwiftUI

struct PurchaseOrdersListView: View {
    @StateObject private var viewModel = ApprovalViewModel()
    @StateObject private var activeUserViewModel = ActiveUserViewModel()
    @State private var searchText = ""
    @State private var selectedOrder: PurchaseOrderResponse?
    @State private var rejectReason = ""

    private var filteredOrders: [PurchaseOrderResponse] {
        viewModel.orders.filter { order in
            searchText.isEmpty
                || order.poNumber.localizedCaseInsensitiveContains(searchText)
                || order.supplierName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ModernPage(
            title: "Persetujuan",
            subtitle: "Tinjau purchase order yang menunggu keputusan"
        ) {
            Button {
                Task { await viewModel.load() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
        } content: {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 210), spacing: 14)],
                spacing: 14
            ) {
                StatTile(
                    title: "Menunggu Persetujuan",
                    value: "\(viewModel.orders.count)",
                    icon: "clock.badge.exclamationmark.fill",
                    tint: .orange
                )
                StatTile(
                    title: "Total Nilai",
                    value: viewModel.orders.reduce(0) {
                        $0 + ($1.items?.reduce(0) { $0 + $1.subtotal } ?? 0)
                    }.idr,
                    icon: "doc.text.fill",
                    tint: .blue
                )
            }

            ModernCard {
                SearchField(prompt: "Cari nomor PO atau supplier", text: $searchText)
            }

            content
        }
        .task {
            async let approvals: Void = viewModel.load()
            async let user: Void = activeUserViewModel.load()
            _ = await (approvals, user)
        }
        .sheet(item: $selectedOrder) { order in
            RejectOrderView(order: order, reason: $rejectReason) {
                Task {
                    await viewModel.reject(order, reason: rejectReason)
                    rejectReason = ""
                    selectedOrder = nil
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.orders.isEmpty {
            LoadingCard(text: "Memuat pengajuan purchase order...")
        } else if let error = viewModel.errorMessage, viewModel.orders.isEmpty {
            ErrorCard(message: error) { Task { await viewModel.load() } }
        } else if filteredOrders.isEmpty {
            EmptyCard(
                title: "Tidak ada pengajuan",
                message: "Semua purchase order sudah diproses.",
                icon: "checkmark.seal"
            )
        } else {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 350, maximum: 560), spacing: 14)],
                spacing: 14
            ) {
                ForEach(filteredOrders) { order in
                    ApprovalOrderCard(
                        order: order,
                        currentUser: activeUserViewModel.currentUser,
                        isProcessing: viewModel.processingID == order.id,
                        approve: { Task { await viewModel.approve(order) } },
                        reject: {
                            rejectReason = ""
                            selectedOrder = order
                        }
                    )
                }
            }
        }
    }
}

private struct ApprovalOrderCard: View {
    let order: PurchaseOrderResponse
    let currentUser: UserResponse?
    let isProcessing: Bool
    let approve: () -> Void
    let reject: () -> Void

    private var total: Double {
        order.items?.reduce(0) { $0 + $1.subtotal } ?? 0
    }

    var body: some View {
        ModernCard {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(order.poNumber).font(.headline.monospaced())
                    Label(order.supplierName, systemImage: "building.2.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(
                    text: order.status.replacingOccurrences(of: "_", with: " "),
                    color: .orange
                )
            }

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Tanggal").font(.caption2).foregroundStyle(.secondary)
                    Text(order.orderDate.apiDisplayDate).font(.caption)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("Total Pengajuan").font(.caption2).foregroundStyle(.secondary)
                    Text(total.idr).font(.title3.bold())
                }
            }

            if let notes = order.notes, !notes.isEmpty {
                Text(notes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.primary.opacity(0.04))
                    .clipShape(RoundedRectangle(cornerRadius: 9))
            }

            Divider()

            HStack(alignment: .bottom, spacing: 12) {
                Text("Status: \(order.status.replacingOccurrences(of: "_", with: " "))")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()

                if canProcess {
                    HStack(spacing: 10) {
                        Button {
                            reject()
                        } label: {
                            Label("Tolak", systemImage: "xmark")
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)

                        Button(action: approve) {
                            if isProcessing {
                                ProgressView().controlSize(.small)
                            } else {
                                Label("Setujui", systemImage: "checkmark")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    }
                    .disabled(isProcessing)
                } else {
                    Text("Aksi tidak tersedia untuk role ini.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var canProcess: Bool {
        guard let currentUser else { return false }
        return currentUser.normalizedRole == "MANAGEMENT"
            && ["PENDING", "REQUESTED", "WAITING_APPROVAL"].contains(order.status.uppercased())
    }
}

private struct RejectOrderView: View {
    @Environment(\.dismiss) private var dismiss
    let order: PurchaseOrderResponse
    @Binding var reason: String
    let reject: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Tolak Purchase Order").font(.title2.bold())
                    Text(order.poNumber).font(.caption.monospaced()).foregroundStyle(.secondary)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill").font(.title2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }

            Text("Alasan penolakan akan dikirim ke tim gudang.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextEditor(text: $reason)
                .padding(8)
                .frame(height: 120)
                .background(Color.primary.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            HStack {
                Button("Batal") { dismiss() }
                Spacer()
                Button("Tolak Pengajuan", action: reject)
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 470)
    }
}
