import SwiftUI

struct IngredientsListView: View {
    @StateObject private var viewModel = IngredientViewModel()
    @EnvironmentObject private var session: SessionManager
    @State private var searchText = ""
    @State private var lowStockOnly = false
    @State private var showingCreate = false
    @State private var editingIngredient: IngredientResponse?
    @State private var stockRequestIngredient: IngredientResponse?
    @State private var showingSubmit = false
    @State private var showingUserDetail = false
    @StateObject private var warehouseViewModel = WarehouseViewModel()
    @StateObject private var activeUserViewModel = ActiveUserViewModel()
    @StateObject private var stockRequestViewModel = WarehouseStockRequestViewModel()

    private var canCreate: Bool {
        ["ADMIN", "GUDANG"].contains(session.normalizedRole)
    }

    private var canSubmit: Bool { session.normalizedRole == "MANAGEMENT" }

    private var filteredIngredients: [IngredientResponse] {
        viewModel.ingredients.filter { ingredient in
            let matchesSearch = searchText.isEmpty
                || ingredient.name.localizedCaseInsensitiveContains(searchText)
                || ingredient.code.localizedCaseInsensitiveContains(searchText)
                || ingredient.supplierName.localizedCaseInsensitiveContains(searchText)
            return matchesSearch && (!lowStockOnly || ingredient.isLowStock)
        }
    }

    var body: some View {
        ModernPage(
            title: "Bahan Baku",
            subtitle: "Pantau stok, nilai persediaan, dan supplier"
        ) {
            HStack {
                ActiveUserProfileView(
                    user: activeUserViewModel.currentUser,
                    isLoading: activeUserViewModel.isLoading || warehouseViewModel.isLoading
                ) {
                    showingUserDetail = true
                }
                Button {
                    Task { await loadPage() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)

                if canCreate {
                    Button { showingCreate = true } label: {
                        PrimaryActionLabel(title: "Tambah Bahan", icon: "plus")
                    }
                    .buttonStyle(.plain)
                }
                if canSubmit {
                    Button { showingSubmit = true } label: {
                        PrimaryActionLabel(title: "Ajukan Bahan Baku Baru", icon: "paperplane.fill")
                    }
                    .buttonStyle(.plain)
                }
            }
        } content: {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 205), spacing: 14)],
                spacing: 14
            ) {
                StatTile(
                    title: "Total Bahan",
                    value: "\(viewModel.ingredients.count)",
                    icon: "shippingbox.fill",
                    tint: .blue
                )
                StatTile(
                    title: "Stok Rendah",
                    value: "\(viewModel.ingredients.filter(\.isLowStock).count)",
                    icon: "exclamationmark.triangle.fill",
                    tint: .red
                )
                StatTile(
                    title: "Nilai Inventori",
                    value: viewModel.ingredients
                        .reduce(0) { $0 + ($1.currentStock * $1.costPrice) }.idr,
                    icon: "banknote.fill",
                    tint: .green
                )
            }

            ModernCard {
                HStack {
                    SearchField(prompt: "Cari bahan, kode, atau supplier", text: $searchText)
                    Toggle("Stok rendah", isOn: $lowStockOnly)
                        .toggleStyle(.switch)
                        .fixedSize()
                }
            }

            content

            StockMovementView(
                movements: warehouseViewModel.response?.stockMovements ?? [],
                message: warehouseViewModel.errorMessage
            )
        }
        .task {
            await loadPage()
        }
        .onReceive(NotificationCenter.default.publisher(for: .stockRequestsChanged)) { _ in
            Task { await loadPage() }
        }
        .sheet(isPresented: $showingCreate) {
            IngredientFormView(ingredient: nil, viewModel: viewModel)
        }
        .sheet(item: $editingIngredient) { ingredient in
            IngredientFormView(ingredient: ingredient, viewModel: viewModel)
        }
        .sheet(isPresented: $showingSubmit) {
            SubmitNewIngredientView(viewModel: viewModel)
        }
        .sheet(item: $stockRequestIngredient) { ingredient in
            StockUpdateRequestView(
                ingredient: ingredient,
                ingredients: viewModel.ingredients,
                viewModel: stockRequestViewModel
            )
        }
        .sheet(isPresented: $showingUserDetail) {
            if let user = activeUserViewModel.currentUser {
                UserDetailSheet(userID: user.id, fallback: user)
            }
        }
    }

    private func loadPage() async {
        async let inventory: Void = viewModel.load()
        await warehouseViewModel.load()
        await activeUserViewModel.load(using: warehouseViewModel.response?.currentUser)
        _ = await inventory
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.ingredients.isEmpty {
            LoadingCard(text: "Memuat inventori...")
        } else if let error = viewModel.errorMessage, viewModel.ingredients.isEmpty {
            ErrorCard(message: error) { Task { await viewModel.load() } }
        } else if filteredIngredients.isEmpty {
            EmptyCard(
                title: "Bahan baku tidak ditemukan",
                message: "Tidak ada data yang cocok dengan filter.",
                icon: "shippingbox"
            )
        } else {
            ModernCard(title: "Inventori", subtitle: "\(filteredIngredients.count) bahan ditampilkan") {
                VStack(spacing: 0) {
                    ForEach(filteredIngredients) { ingredient in
                        IngredientRow(
                            ingredient: ingredient,
                            canEdit: canCreate,
                            canRequestStock: session.normalizedRole == "GUDANG",
                            edit: { editingIngredient = ingredient },
                            requestStock: { stockRequestIngredient = ingredient }
                        )
                        if ingredient.id != filteredIngredients.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }
}

private struct IngredientRow: View {
    let ingredient: IngredientResponse
    let canEdit: Bool
    let canRequestStock: Bool
    let edit: () -> Void
    let requestStock: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: ingredient.isLowStock ? "exclamationmark.triangle.fill" : "leaf.fill")
                .foregroundStyle(ingredient.isLowStock ? .red : .green)
                .frame(width: 38, height: 38)
                .background((ingredient.isLowStock ? Color.red : Color.green).opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(ingredient.name).font(.subheadline.weight(.semibold))
                Text("\(ingredient.code) • \(ingredient.supplierName)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(ingredient.currentStock.tidyNumber) \(ingredient.unit)")
                    .font(.subheadline.bold())
                Text("Minimum \(ingredient.minimumStock.tidyNumber)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 140, alignment: .trailing)

            Text(ingredient.costPrice.idr)
                .font(.caption)
                .frame(width: 100, alignment: .trailing)

            if let purchasePrice = ingredient.purchasePrice, let packSize = ingredient.packSize {
                Text("\(purchasePrice.idr) / \(packSize.tidyNumber) \(ingredient.unit)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(width: 150, alignment: .trailing)
            }

            StatusPill(
                text: ingredient.isLowStock ? "Stok Rendah" : "Aman",
                color: ingredient.isLowStock ? .red : .green
            )
            .frame(width: 100)

            if canEdit || canRequestStock {
                VStack(alignment: .trailing, spacing: 6) {
                    if canEdit {
                        Button("Edit", systemImage: "pencil", action: edit)
                            .buttonStyle(.borderless)
                    }
                    if canRequestStock {
                        Button(
                            "Permintaan Update Stok",
                            systemImage: "shippingbox.and.arrow.backward",
                            action: requestStock
                        )
                        .buttonStyle(.borderless)
                    }
                }
                .frame(width: 175, alignment: .trailing)
            }
        }
        .padding(.vertical, 12)
    }
}

private struct IngredientFormView: View {
    @Environment(\.dismiss) private var dismiss
    let ingredient: IngredientResponse?
    @ObservedObject var viewModel: IngredientViewModel
    @State private var code = ""
    @State private var name = ""
    @State private var supplierID = 0
    @State private var unit = ""
    @State private var minimumStock = ""
    @State private var costPrice = ""
    @State private var purchasePrice = ""
    @State private var packSize = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(
                title: ingredient == nil ? "Tambah Bahan Baku" : "Edit Bahan Baku",
                subtitle: ingredient == nil ? "Stok awal otomatis 0" : "Perbarui harga dan ukuran kemasan"
            )
            Divider()
            Form {
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
                TextField("Kode bahan", text: $code)
                TextField("Nama bahan", text: $name)
                Picker("Supplier", selection: $supplierID) {
                    Text("Pilih supplier").tag(0)
                    ForEach(viewModel.suppliers) { supplier in
                        Text(supplier.name).tag(supplier.id)
                    }
                }
                TextField("Satuan, contoh: gram/ml", text: $unit)
                TextField("Minimum stok", text: $minimumStock)
                TextField("Harga kemasan", text: $purchasePrice)
                TextField("Isi kemasan", text: $packSize)
                if let price = Double(purchasePrice), let size = Double(packSize), size > 0 {
                    Text("Harga per \(unit.isEmpty ? "unit" : unit): \((price / size).idr)")
                        .foregroundStyle(.secondary)
                }
            }
            .formStyle(.grouped)
            .padding(10)
            Divider()
            SheetFormFooter(
                isSaving: isSaving,
                isValid: isValid,
                saveTitle: ingredient == nil ? "Simpan Bahan" : "Simpan Perubahan",
                save: { Task { await save() } }
            )
        }
        .frame(width: 520, height: 520)
        .onAppear {
            supplierID = viewModel.suppliers.first?.id ?? 0
            guard let ingredient else { return }
            code = ingredient.code
            name = ingredient.name
            supplierID = viewModel.suppliers.first(where: { $0.name == ingredient.supplierName })?.id ?? supplierID
            unit = ingredient.unit
            minimumStock = ingredient.minimumStock.tidyNumber
            purchasePrice = ingredient.purchasePrice.map { $0.tidyNumber } ?? ""
            packSize = ingredient.packSize.map { $0.tidyNumber } ?? ""
        }
    }

    private var isValid: Bool {
        !code.isEmpty && !name.isEmpty && supplierID != 0 && !unit.isEmpty
            && (Double(minimumStock) ?? -1) >= 0
            && (Double(purchasePrice) ?? 0) > 0
            && (Double(packSize) ?? 0) > 0
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            let request = CreateIngredientRequest(
                code: code,
                name: name,
                supplierId: supplierID,
                unit: unit,
                minimumStock: Double(minimumStock) ?? 0,
                costPrice: 0,
                purchasePrice: Double(purchasePrice) ?? 0,
                packSize: Double(packSize) ?? 0
            )
            if let ingredient {
                try await viewModel.update(id: ingredient.id, request: request)
            } else {
                try await viewModel.create(request)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
