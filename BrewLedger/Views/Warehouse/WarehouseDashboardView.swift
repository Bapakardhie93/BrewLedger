import SwiftUI

struct WarehouseDashboardView: View {
    @StateObject private var warehouseViewModel = WarehouseViewModel()
    @StateObject private var requestViewModel = WarehouseStockRequestViewModel()
    @StateObject private var activeUserViewModel = ActiveUserViewModel()
    @State private var showingUserDetail = false

    private var lowStockItems: [WarehouseIngredientResponse] {
        (warehouseViewModel.response?.inventory ?? []).filter {
            $0.currentStock <= $0.minimumStock
        }
    }

    private var ownRequests: [StockRequestResponse] {
        guard let fullName = activeUserViewModel.currentUser?.fullName else {
            return requestViewModel.requests
        }
        return requestViewModel.requests.filter {
            $0.requestedByName.caseInsensitiveCompare(fullName) == .orderedSame
        }
    }

    var body: some View {
        ModernPage(
            title: "Dashboard Gudang",
            subtitle: "Ringkasan inventori, pengajuan, dan aktivitas gudang"
        ) {
            HStack {
                ActiveUserProfileView(
                    user: activeUserViewModel.currentUser,
                    isLoading: activeUserViewModel.isLoading || warehouseViewModel.isLoading
                ) {
                    showingUserDetail = true
                }
                Button {
                    Task { await load() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
            }
        } content: {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 210), spacing: 14)],
                spacing: 14
            ) {
                StatTile(
                    title: "Total Bahan Baku",
                    value: "\(warehouseViewModel.response?.totalIngredients ?? 0)",
                    icon: "shippingbox.fill",
                    tint: .blue
                )
                StatTile(
                    title: "Stok Menipis",
                    value: "\(warehouseViewModel.response?.lowStockCount ?? lowStockItems.count)",
                    icon: "exclamationmark.triangle.fill",
                    tint: .red
                )
                StatTile(
                    title: "Approval Pending",
                    value: "\(warehouseViewModel.response?.requestApprovalCount ?? 0)",
                    icon: "bell.badge.fill",
                    tint: .orange
                )
                StatTile(
                    title: "Pengajuan Stok",
                    value: "\(ownRequests.filter { $0.status != "COMPLETED" }.count)",
                    icon: "shippingbox.and.arrow.backward.fill",
                    tint: .purple
                )
            }

            lowStockSection

            StockMovementView(
                movements: warehouseViewModel.response?.stockMovements ?? [],
                message: warehouseViewModel.errorMessage
            )

            ModernCard(
                title: "Pengajuan Stok Saya",
                subtitle: "Status permintaan update stok terbaru"
            ) {
                StockRequestListContent(requests: Array(ownRequests.prefix(6)))
            }
        }
        .task { await load() }
        .onReceive(NotificationCenter.default.publisher(for: .stockRequestsChanged)) { _ in
            Task { await load() }
        }
        .sheet(isPresented: $showingUserDetail) {
            if let user = activeUserViewModel.currentUser {
                UserDetailSheet(userID: user.id, fallback: user)
            }
        }
    }

    @ViewBuilder
    private var lowStockSection: some View {
        ModernCard(
            title: "Bahan Baku Stok Rendah",
            subtitle: "\(lowStockItems.count) bahan perlu diperhatikan"
        ) {
            if lowStockItems.isEmpty {
                Text("Tidak ada bahan baku dengan stok rendah.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(lowStockItems.prefix(8)) { ingredient in
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(ingredient.name).font(.subheadline.bold())
                                Text("\(ingredient.code) • \(ingredient.supplierName)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("\(ingredient.currentStock.tidyNumber) \(ingredient.unit)")
                                .font(.subheadline.bold())
                            StatusPill(text: "Stok Rendah", color: .red)
                        }
                        .padding(.vertical, 9)
                        Divider()
                    }
                }
            }
        }
    }

    private func load() async {
        async let requests: Void = requestViewModel.load()
        await warehouseViewModel.load()
        await activeUserViewModel.load(using: warehouseViewModel.response?.currentUser)
        _ = await requests
    }
}

struct WarehouseStockMovementView: View {
    @StateObject private var viewModel = WarehouseViewModel()

    var body: some View {
        ModernPage(
            title: "Riwayat Stok",
            subtitle: "Pergerakan stok bahan baku terbaru"
        ) {
            Button {
                Task { await viewModel.load() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
        } content: {
            StockMovementView(
                movements: viewModel.response?.stockMovements ?? [],
                message: viewModel.errorMessage
            )
        }
        .task { await viewModel.load() }
    }
}

struct WarehouseStockRequestsView: View {
    @StateObject private var ingredientViewModel = IngredientViewModel()
    @StateObject private var requestViewModel = WarehouseStockRequestViewModel()
    @StateObject private var activeUserViewModel = ActiveUserViewModel()
    @State private var showingForm = false

    var body: some View {
        ModernPage(
            title: "Pengajuan Update Stok",
            subtitle: "Pantau status permintaan stok yang membutuhkan persetujuan"
        ) {
            HStack {
                Button {
                    Task { await requestViewModel.load() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)

                Button {
                    showingForm = true
                } label: {
                    PrimaryActionLabel(title: "Buat Permintaan", icon: "plus")
                }
                .buttonStyle(.plain)
            }
        } content: {
            if let error = requestViewModel.errorMessage {
                requestBanner(error, color: .red, icon: "xmark.octagon.fill")
            }
            if let success = requestViewModel.successMessage {
                requestBanner(success, color: .green, icon: "checkmark.circle.fill")
            }

            ModernCard(
                title: "Daftar Pengajuan",
                subtitle: "\(requestViewModel.requests.count) pengajuan"
            ) {
                StockRequestListContent(
                    requests: requestViewModel.requests,
                    currentUser: activeUserViewModel.currentUser,
                    processingID: requestViewModel.processingID,
                    process: { request in
                        Task { await requestViewModel.process(request) }
                    },
                    complete: { request in
                        Task { await requestViewModel.complete(request) }
                    },
                    reject: { request in
                        Task { await requestViewModel.reject(request) }
                    }
                )
            }
        }
        .task {
            async let ingredients: Void = ingredientViewModel.load()
            async let requests: Void = requestViewModel.load()
            async let user: Void = activeUserViewModel.load()
            _ = await (ingredients, requests, user)
        }
        .onReceive(NotificationCenter.default.publisher(for: .stockRequestsChanged)) { _ in
            Task { await requestViewModel.load() }
        }
        .sheet(isPresented: $showingForm) {
            StockUpdateRequestView(
                ingredient: nil,
                ingredients: ingredientViewModel.ingredients,
                viewModel: requestViewModel
            )
        }
    }

    private func requestBanner(_ message: String, color: Color, icon: String) -> some View {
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

struct StockRequestListContent: View {
    let requests: [StockRequestResponse]
    var currentUser: UserResponse? = nil
    var processingID: Int? = nil
    var process: ((StockRequestResponse) -> Void)? = nil
    var complete: ((StockRequestResponse) -> Void)? = nil
    var reject: ((StockRequestResponse) -> Void)? = nil
    @State private var selectedRequest: StockRequestResponse?

    var body: some View {
        Group {
            if requests.isEmpty {
                Text("Belum ada pengajuan update stok.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(requests) { request in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(request.ingredientName).font(.subheadline.bold())
                                    Text(request.requestNumber)
                                        .font(.caption.monospaced())
                                        .foregroundStyle(.secondary)
                                    if let notes = request.notes, !notes.isEmpty {
                                        Text(notes)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                }
                                Spacer()
                                Text("\(request.requestedQuantity.tidyNumber) \(request.unit)")
                                    .font(.caption.bold())
                                StatusPill(text: request.status, color: statusColor(request.status))
                                Text(request.requestedAt.apiDisplayDate)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 130, alignment: .trailing)
                            }

                            HStack(spacing: 10) {
                                Button {
                                    selectedRequest = request
                                } label: {
                                    Label("Detail", systemImage: "doc.text.magnifyingglass")
                                }
                                .buttonStyle(.bordered)

                                Spacer()

                                if canProcess(request), let process {
                                    Button {
                                        process(request)
                                    } label: {
                                        actionLabel(
                                            title: processTitle(for: request),
                                            icon: "gearshape.2",
                                            isProcessing: processingID == request.id
                                        )
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.blue)
                                }
                                if canComplete(request), let complete {
                                    Button {
                                        complete(request)
                                    } label: {
                                        actionLabel(
                                            title: "Selesaikan",
                                            icon: "checkmark.seal",
                                            isProcessing: processingID == request.id
                                        )
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(.green)
                                }
                                if canReject(request), let reject {
                                    Button {
                                        reject(request)
                                    } label: {
                                        actionLabel(
                                            title: "Tolak",
                                            icon: "xmark",
                                            isProcessing: processingID == request.id
                                        )
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(.red)
                                }
                                if !canProcess(request) && !canComplete(request) && !canReject(request) {
                                    Text(statusHint(for: request))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.trailing)
                                }
                            }
                            .disabled(processingID == request.id)
                        }
                        .padding(.vertical, 10)
                        Divider()
                    }
                }
            }
        }
        .sheet(item: $selectedRequest) { request in
            StockRequestDetailView(request: request)
        }
    }

    private func statusColor(_ status: String) -> Color {
        switch status.uppercased() {
        case "COMPLETED": return .green
        case "PROCESSING": return .blue
        case "REJECTED": return .red
        case "APPROVED": return .mint
        default: return .orange
        }
    }

    private func canProcess(_ request: StockRequestResponse) -> Bool {
        guard let role = currentUser?.normalizedRole else { return false }
        return roleCanAct(role, in: processorRoles(for: request))
            && !isRequester(request)
            && !isRequesterRole(request)
            && ["REQUESTED", "PENDING", "WAITING_APPROVAL"].contains(request.status.uppercased())
    }

    private func canComplete(_ request: StockRequestResponse) -> Bool {
        guard let role = currentUser?.normalizedRole else { return false }
        return roleCanAct(role, in: processorRoles(for: request))
            && !isRequester(request)
            && !isRequesterRole(request)
            && request.status.uppercased() == "PROCESSING"
    }

    private func canReject(_ request: StockRequestResponse) -> Bool {
        guard let role = currentUser?.normalizedRole else { return false }
        return roleCanAct(role, in: processorRoles(for: request))
            && !isRequester(request)
            && !isRequesterRole(request)
            && ["REQUESTED", "PENDING", "WAITING_APPROVAL", "PROCESSING"].contains(request.status.uppercased())
    }

    private func processTitle(for request: StockRequestResponse) -> String {
        currentUser?.canActAsManagement == true ? "Approve" : "Proses"
    }

    @ViewBuilder
    private func actionLabel(title: String, icon: String, isProcessing: Bool) -> some View {
        if isProcessing {
            ProgressView().controlSize(.small)
        } else {
            Label(title, systemImage: icon)
        }
    }

    private func isRequester(_ request: StockRequestResponse) -> Bool {
        guard let currentUser else { return false }
        let currentIdentifiers = [
            currentUser.fullName,
            currentUser.username
        ].map(\.normalizedIdentity)

        let requesterIdentifiers = [
            request.requestedByName,
            request.requestedByUsername
        ].compactMap { $0?.normalizedIdentity }

        return requesterIdentifiers.contains { currentIdentifiers.contains($0) }
    }

    private func isRequesterRole(_ request: StockRequestResponse) -> Bool {
        guard let currentRole = currentUser?.normalizedRole else { return false }
        let requesterRole = (request.requestedByRole ?? request.createdByRole)?.normalizedRoleName
        return requesterRole == currentRole
    }

    private func statusHint(for request: StockRequestResponse) -> String {
        if isRequester(request) || isRequesterRole(request) {
            return "Menunggu diproses role tujuan"
        }
        if ["COMPLETED", "APPROVED", "REJECTED"].contains(request.status.uppercased()) {
            return "Status akhir: \(request.status)"
        }
        return "Aksi tidak tersedia untuk role ini."
    }

    private func processorRoles(for request: StockRequestResponse) -> Set<String> {
        let explicitRoles = [
            request.targetRole,
            request.assignedRole,
            request.requiredApprovalRole
        ]
        .compactMap { $0?.normalizedRoleName }
        .filter { !$0.isEmpty }

        if !explicitRoles.isEmpty {
            return Set(explicitRoles)
        }

        let creatorRole = (request.requestedByRole ?? request.createdByRole)?.normalizedRoleName
        switch creatorRole {
        case "GUDANG":
            return ["MANAGEMENT"]
        case "MANAGEMENT", "ADMIN":
            return ["GUDANG"]
        default:
            return ["MANAGEMENT", "GUDANG"]
        }
    }

    private func roleCanAct(_ role: String, in processorRoles: Set<String>) -> Bool {
        processorRoles.contains(role)
            || (role == "ADMIN" && processorRoles.contains("MANAGEMENT"))
    }
}

private struct StockRequestDetailView: View {
    let request: StockRequestResponse

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(title: "Detail Pengajuan", subtitle: request.requestNumber)
            Divider()
            Form {
                LabeledContent("Bahan baku", value: request.ingredientName)
                LabeledContent("Kode", value: request.ingredientCode)
                LabeledContent(
                    "Jumlah diajukan",
                    value: "\(request.requestedQuantity.tidyNumber) \(request.unit)"
                )
                LabeledContent("Status", value: request.status)
                LabeledContent("Diajukan oleh", value: request.requestedByName)
                LabeledContent("Tanggal pengajuan", value: request.requestedAt.apiDisplayDate)
                if let processedByName = request.processedByName {
                    LabeledContent("Diproses oleh", value: processedByName)
                }
                if let processedAt = request.processedAt {
                    LabeledContent("Tanggal proses", value: processedAt.apiDisplayDate)
                }
                if let completedAt = request.completedAt {
                    LabeledContent("Tanggal selesai", value: completedAt.apiDisplayDate)
                }
                Section("Catatan") {
                    Text(request.notes?.isEmpty == false ? request.notes! : "Tidak ada catatan.")
                }
            }
            .formStyle(.grouped)
            .padding(10)
        }
        .frame(width: 560, height: 580)
    }
}

struct StockUpdateRequestView: View {
    @Environment(\.dismiss) private var dismiss
    let ingredient: IngredientResponse?
    let ingredients: [IngredientResponse]
    @ObservedObject var viewModel: WarehouseStockRequestViewModel

    @State private var ingredientID = 0
    @State private var quantity = ""
    @State private var updateType: StockUpdateType = .addition
    @State private var reason = ""
    @State private var additionalNotes = ""

    private var selectedIngredient: IngredientResponse? {
        ingredient ?? ingredients.first(where: { $0.id == ingredientID })
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(
                title: "Permintaan Update Stok",
                subtitle: "Stok tidak berubah sebelum permintaan diproses backend"
            )
            Divider()
            Form {
                if let error = viewModel.errorMessage {
                    Text(error).foregroundStyle(.red)
                }

                if ingredient == nil {
                    Picker("Bahan baku", selection: $ingredientID) {
                        Text("Pilih bahan baku").tag(0)
                        ForEach(ingredients) { item in
                            Text("\(item.name) (\(item.code))").tag(item.id)
                        }
                    }
                } else {
                    LabeledContent("Bahan baku", value: ingredient?.name ?? "-")
                }

                LabeledContent(
                    "Stok saat ini",
                    value: selectedIngredient.map {
                        "\($0.currentStock.tidyNumber) \($0.unit)"
                    } ?? "-"
                )

                TextField("Jumlah stok yang diajukan", text: $quantity)

                Picker("Jenis update stok", selection: $updateType) {
                    ForEach(StockUpdateType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                }

                TextField("Alasan pengajuan", text: $reason)

                Section("Catatan tambahan") {
                    TextEditor(text: $additionalNotes)
                        .frame(minHeight: 90)
                }

                Text("Permintaan ini hanya membuat request berstatus pending dan tidak mengubah stok secara langsung.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .formStyle(.grouped)
            .padding(10)
            Divider()
            SheetFormFooter(
                isSaving: viewModel.isSubmitting,
                isValid: isValid,
                saveTitle: "Kirim Permintaan",
                save: { Task { await submit() } }
            )
        }
        .frame(width: 560, height: 650)
        .onAppear {
            ingredientID = ingredient?.id ?? ingredients.first?.id ?? 0
        }
    }

    private var isValid: Bool {
        selectedIngredient != nil
            && (Double(quantity) ?? 0) > 0
            && !reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func submit() async {
        guard let selectedIngredient else { return }
        let succeeded = await viewModel.submit(
            WarehouseStockUpdateRequest(
                ingredientId: selectedIngredient.id,
                requestedQuantity: Double(quantity) ?? 0,
                updateType: updateType,
                reason: reason.trimmingCharacters(in: .whitespacesAndNewlines),
                additionalNotes: additionalNotes
            )
        )
        if succeeded {
            dismiss()
        }
    }
}
