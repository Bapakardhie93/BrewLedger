import SwiftUI

struct ApprovalListView: View {
    @StateObject private var viewModel = ApprovalViewModel()
    @StateObject private var activeUserViewModel = ActiveUserViewModel()
    @State private var selectedApproval: ApprovalRequest?
    @State private var rejectingApproval: ApprovalRequest?
    @State private var rejectingStockRequest: StockRequestResponse?
    @State private var rejectReason = ""

    var body: some View {
        ModernPage(
            title: "Persetujuan",
            subtitle: "Tinjau pengajuan stok dan approval operasional"
        ) {
            Button {
                Task { await viewModel.loadManagementApprovals() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
        } content: {
            StatTile(
                title: "Menunggu Approval",
                value: "\(pendingCount)",
                icon: "shippingbox.and.arrow.backward.fill",
                tint: .orange
            )

            if let error = viewModel.errorMessage {
                approvalBanner(error, color: .red, icon: "xmark.octagon.fill")
            }
            if let success = viewModel.successMessage {
                approvalBanner(success, color: .green, icon: "checkmark.circle.fill")
            }

            if viewModel.isLoading && pendingCount == 0 {
                LoadingCard(text: "Memuat daftar persetujuan...")
            } else if pendingCount == 0 {
                EmptyCard(
                    title: "Tidak ada pengajuan",
                    message: "Semua pengajuan sudah diproses.",
                    icon: "checkmark.seal"
                )
            } else {
                if !activeStockRequests.isEmpty {
                    ModernCard(
                        title: "Pengajuan Update Stok",
                        subtitle: "\(activeStockRequests.count) pengajuan perlu ditinjau"
                    ) {
                        StockRequestListContent(
                            requests: activeStockRequests,
                            currentUser: activeUserViewModel.currentUser,
                            processingID: viewModel.processingID,
                            process: { request in
                                Task { await viewModel.process(request) }
                            },
                            complete: { request in
                                Task { await viewModel.complete(request) }
                            },
                            reject: { request in
                                rejectReason = ""
                                rejectingStockRequest = request
                            }
                        )
                    }
                }

                if !viewModel.ingredientApprovals.isEmpty {
                    ModernCard(
                        title: "Approval Terpusat",
                        subtitle: "\(viewModel.ingredientApprovals.count) approval dari backend"
                    ) {
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 360, maximum: 560), spacing: 14)],
                            spacing: 14
                        ) {
                            ForEach(viewModel.ingredientApprovals) { approval in
                                ApprovalIngredientCard(
                                    approval: approval,
                                    currentUser: activeUserViewModel.currentUser,
                                    isProcessing: viewModel.processingID == approval.id,
                                    detail: { selectedApproval = approval },
                                    approve: { Task { await viewModel.approve(approval) } },
                                    reject: {
                                        rejectReason = ""
                                        rejectingApproval = approval
                                    }
                                )
                            }
                        }
                    }
                }
            }
        }
        .task {
            async let approvals: Void = viewModel.loadManagementApprovals()
            async let user: Void = activeUserViewModel.load()
            _ = await (approvals, user)
        }
        .onReceive(NotificationCenter.default.publisher(for: .stockRequestsChanged)) { _ in
            Task { await viewModel.loadManagementApprovals() }
        }
        .sheet(item: $selectedApproval) { approval in
            ApprovalDetailView(approval: approval)
        }
        .sheet(item: $rejectingApproval) { approval in
            RejectIngredientApprovalView(reason: $rejectReason) {
                Task {
                    await viewModel.reject(approval, reason: rejectReason)
                    rejectingApproval = nil
                }
            }
        }
        .sheet(item: $rejectingStockRequest) { request in
            RejectStockRequestView(request: request, reason: $rejectReason) {
                Task {
                    await viewModel.reject(request, reason: rejectReason)
                    rejectingStockRequest = nil
                }
            }
        }
    }

    private var activeStockRequests: [StockRequestResponse] {
        viewModel.stockRequests.filter {
            !["COMPLETED", "REJECTED"].contains($0.status.uppercased())
        }
    }

    private var pendingCount: Int {
        activeStockRequests.count + viewModel.ingredientApprovals.count
    }

    private func approvalBanner(_ message: String, color: Color, icon: String) -> some View {
        HStack {
            Image(systemName: icon)
            Text(message).font(.subheadline)
            Spacer()
        }
        .foregroundStyle(color)
        .padding(14)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct ApprovalIngredientCard: View {
    let approval: ApprovalRequest
    let currentUser: UserResponse?
    let isProcessing: Bool
    let detail: () -> Void
    let approve: () -> Void
    let reject: () -> Void

    var body: some View {
        ModernCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(approval.ingredientPayload?.name ?? "Payload tidak valid")
                        .font(.headline)
                    Text(approval.requestNumber ?? "REQ-\(approval.id)")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(text: "PENDING", color: .orange)
            }

            if let payload = approval.ingredientPayload {
                Label("\(payload.code) • \(payload.packSize.tidyNumber) \(payload.unit)", systemImage: "shippingbox")
                    .font(.caption)
                Label(payload.purchasePrice.idr, systemImage: "banknote")
                    .font(.caption)
                Label(approval.requestedByName ?? "-", systemImage: "person")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Divider()

            HStack(alignment: .bottom, spacing: 12) {
                Button {
                    detail()
                } label: {
                    Label("Detail", systemImage: "doc.text.magnifyingglass")
                }
                .buttonStyle(.bordered)

                Spacer()

                if canProcess {
                    HStack(spacing: 10) {
                        Button {
                            reject()
                        } label: {
                            Label("Reject", systemImage: "xmark")
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)

                        Button {
                            approve()
                        } label: {
                            if isProcessing {
                                ProgressView().controlSize(.small)
                            } else {
                                Label("Approve", systemImage: "checkmark")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                    }
                } else {
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 230, alignment: .trailing)
                }
            }
            .disabled(isProcessing)
        }
    }

    private var canProcess: Bool {
        guard ["PENDING", "REQUESTED", "WAITING_APPROVAL"].contains(approval.status.uppercased()),
              let currentUser,
              roleCanAct(currentUser.normalizedRole),
              !isRequester else {
            return false
        }
        return true
    }

    private var isRequester: Bool {
        guard let currentUser else {
            return false
        }
        let currentIdentifiers = [
            currentUser.fullName,
            currentUser.username
        ].map(\.normalizedIdentity)

        let requesterIdentifiers = [
            approval.requestedByName,
            approval.requestedByUsername
        ].compactMap { $0?.normalizedIdentity }

        return requesterIdentifiers.contains { currentIdentifiers.contains($0) }
    }

    private var statusText: String {
        if isRequester {
            return "Status pengajuan: \(approval.status)"
        }
        return "Aksi tidak tersedia untuk role ini."
    }

    private func roleCanAct(_ role: String) -> Bool {
        let targets = [
            approval.targetRole,
            approval.requiredApprovalRole
        ]
        .compactMap { $0?.normalizedRoleName }
        .filter { !$0.isEmpty }

        if !targets.isEmpty {
            return targets.contains(role) || (role == "ADMIN" && targets.contains("MANAGEMENT"))
        }

        let requesterRole = approval.requestedByRole?.normalizedRoleName
        switch requesterRole {
        case "GUDANG":
            return role == "MANAGEMENT" || role == "ADMIN"
        case "MANAGEMENT", "ADMIN":
            return role == "GUDANG"
        default:
            return ["MANAGEMENT", "ADMIN", "GUDANG"].contains(role)
        }
    }
}

struct ApprovalDetailView: View {
    let initialApproval: ApprovalRequest
    @State private var approval: ApprovalRequest
    @State private var errorMessage: String?

    init(approval: ApprovalRequest) {
        initialApproval = approval
        _approval = State(initialValue: approval)
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(
                title: "Detail Pengajuan",
                subtitle: approval.requestNumber ?? "REQ-\(approval.id)"
            )
            Divider()
            Form {
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
                if let payload = approval.ingredientPayload {
                    LabeledContent("Nama", value: payload.name)
                    LabeledContent("Kode", value: payload.code)
                    LabeledContent("Supplier", value: payload.supplierName ?? "ID \(payload.supplierId)")
                    LabeledContent("Unit", value: payload.unit)
                    LabeledContent("Minimum stock", value: payload.minimumStock.tidyNumber)
                    LabeledContent("Harga kemasan", value: payload.purchasePrice.idr)
                    LabeledContent("Isi kemasan", value: "\(payload.packSize.tidyNumber) \(payload.unit)")
                    LabeledContent("Harga per \(payload.unit)", value: (payload.purchasePrice / payload.packSize).idr)
                } else {
                    Text("Payload pengajuan tidak dapat dibaca.").foregroundStyle(.red)
                }
                LabeledContent("Diajukan oleh", value: approval.requestedByName ?? "-")
                LabeledContent("Tanggal", value: approval.submittedAt?.apiDisplayDate ?? "-")
            }
            .formStyle(.grouped)
            .padding(10)
        }
        .frame(width: 540, height: 560)
        .task {
            do {
                approval = try await ApprovalService.shared.approval(id: initialApproval.id)
            } catch {
                errorMessage = "Detail terbaru belum dapat dimuat. \(error.localizedDescription)"
            }
        }
    }
}

private struct RejectIngredientApprovalView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var reason: String
    let reject: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Tolak Pengajuan").font(.title2.bold())
            Text("Tuliskan alasan agar Manajemen dapat memperbaiki pengajuan.")
                .foregroundStyle(.secondary)
            TextEditor(text: $reason)
                .frame(height: 120)
                .padding(8)
                .background(Color.primary.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            HStack {
                Button("Batal") { dismiss() }
                Spacer()
                Button("Kirim Penolakan", action: reject)
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 480)
    }
}

private struct RejectStockRequestView: View {
    @Environment(\.dismiss) private var dismiss
    let request: StockRequestResponse
    @Binding var reason: String
    let reject: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Tolak Pengajuan Stok").font(.title2.bold())
            Text(request.requestNumber).font(.caption.monospaced()).foregroundStyle(.secondary)
            TextEditor(text: $reason)
                .frame(height: 120)
                .padding(8)
                .background(Color.primary.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            HStack {
                Button("Batal") { dismiss() }
                Spacer()
                Button("Kirim Penolakan", action: reject)
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(24)
        .frame(width: 480)
    }
}
