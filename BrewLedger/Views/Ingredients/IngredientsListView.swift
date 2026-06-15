import SwiftUI

struct IngredientsListView: View {
    @StateObject private var viewModel = IngredientViewModel()
    @EnvironmentObject private var session: SessionManager
    @State private var searchText = ""
    @State private var lowStockOnly = false
    @State private var showingCreate = false

    private var canCreate: Bool {
        ["ADMIN", "ROLE_ADMIN", "GUDANG", "ROLE_GUDANG"].contains(session.role)
    }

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
                Button {
                    Task { await viewModel.load() }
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
        }
        .task { await viewModel.load() }
        .sheet(isPresented: $showingCreate) {
            IngredientFormView(viewModel: viewModel)
        }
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
                        IngredientRow(ingredient: ingredient)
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

            StatusPill(
                text: ingredient.isLowStock ? "Stok Rendah" : "Aman",
                color: ingredient.isLowStock ? .red : .green
            )
            .frame(width: 100)
        }
        .padding(.vertical, 12)
    }
}

private struct IngredientFormView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: IngredientViewModel
    @State private var code = ""
    @State private var name = ""
    @State private var supplierID = 0
    @State private var unit = ""
    @State private var minimumStock = ""
    @State private var costPrice = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(title: "Tambah Bahan Baku", subtitle: "Stok awal otomatis 0")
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
                TextField("Harga pokok per unit", text: $costPrice)
            }
            .formStyle(.grouped)
            .padding(10)
            Divider()
            SheetFormFooter(
                isSaving: isSaving,
                isValid: isValid,
                saveTitle: "Simpan Bahan",
                save: { Task { await save() } }
            )
        }
        .frame(width: 520, height: 520)
        .onAppear { supplierID = viewModel.suppliers.first?.id ?? 0 }
    }

    private var isValid: Bool {
        !code.isEmpty && !name.isEmpty && supplierID != 0 && !unit.isEmpty
            && Double(minimumStock) != nil && Double(costPrice) != nil
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await viewModel.create(
                CreateIngredientRequest(
                    code: code,
                    name: name,
                    supplierId: supplierID,
                    unit: unit,
                    minimumStock: Double(minimumStock) ?? 0,
                    costPrice: Double(costPrice) ?? 0
                )
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
