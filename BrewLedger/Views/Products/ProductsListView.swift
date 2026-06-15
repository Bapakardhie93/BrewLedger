import SwiftUI

struct ProductsListView: View {
    @StateObject private var viewModel = ProductViewModel()
    @EnvironmentObject private var session: SessionManager
    @State private var searchText = ""
    @State private var selectedCategory = "Semua"
    @State private var showingCreate = false

    private var canCreate: Bool {
        ["ADMIN", "ROLE_ADMIN", "MANAGEMENT", "ROLE_MANAGEMENT"].contains(session.role)
    }

    private var filteredProducts: [ProductResponse] {
        viewModel.products.filter { product in
            let matchesSearch = searchText.isEmpty
                || product.name.localizedCaseInsensitiveContains(searchText)
                || product.code.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = selectedCategory == "Semua"
                || product.categoryName == selectedCategory
            return matchesSearch && matchesCategory
        }
    }

    private var categoryNames: [String] {
        Array(Set(viewModel.products.map(\.categoryName))).sorted()
    }

    var body: some View {
        ModernPage(
            title: "Produk",
            subtitle: "Kelola katalog minuman dan harga jual"
        ) {
            HStack {
                Button {
                    Task { await viewModel.loadProducts() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)

                if canCreate {
                    Button { showingCreate = true } label: {
                        PrimaryActionLabel(title: "Tambah Produk", icon: "plus")
                    }
                    .buttonStyle(.plain)
                }
            }
        } content: {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 210), spacing: 14)],
                spacing: 14
            ) {
                StatTile(
                    title: "Total Produk",
                    value: "\(viewModel.products.count)",
                    icon: "cup.and.saucer.fill",
                    tint: AppTheme.orange
                )
                StatTile(
                    title: "Produk Aktif",
                    value: "\(viewModel.products.filter(\.active).count)",
                    icon: "checkmark.seal.fill",
                    tint: .green
                )
                StatTile(
                    title: "Kategori",
                    value: "\(Set(viewModel.products.map(\.categoryName)).count)",
                    icon: "square.grid.2x2.fill",
                    tint: .blue
                )
            }

            ModernCard {
                HStack(spacing: 12) {
                    SearchField(prompt: "Cari nama atau kode produk", text: $searchText)
                    Picker("Kategori", selection: $selectedCategory) {
                        Text("Semua").tag("Semua")
                        ForEach(categoryNames, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    .frame(width: 190)
                }
            }

            content
        }
        .task {
            await viewModel.loadProducts()
            if canCreate {
                await viewModel.loadCategories()
            }
        }
        .sheet(isPresented: $showingCreate) {
            ProductFormView(viewModel: viewModel)
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.products.isEmpty {
            LoadingCard(text: "Memuat katalog produk...")
        } else if let error = viewModel.errorMessage, viewModel.products.isEmpty {
            ErrorCard(message: error) {
                Task { await viewModel.loadProducts() }
            }
        } else if filteredProducts.isEmpty {
            EmptyCard(
                title: "Produk tidak ditemukan",
                message: "Coba ubah kata kunci atau kategori.",
                icon: "cup.and.saucer"
            )
        } else {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 275, maximum: 420), spacing: 14)],
                spacing: 14
            ) {
                ForEach(filteredProducts) { product in
                    ProductCard(product: product)
                }
            }
        }
    }
}

private struct ProductCard: View {
    let product: ProductResponse

    var body: some View {
        ModernCard {
            HStack(alignment: .top) {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.title2)
                    .foregroundStyle(AppTheme.orange)
                    .frame(width: 46, height: 46)
                    .background(AppTheme.orange.opacity(0.13))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                Spacer()
                StatusPill(
                    text: product.active ? "Aktif" : "Nonaktif",
                    color: product.active ? .green : .gray
                )
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(product.name)
                    .font(.headline)
                Text(product.code)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }

            HStack {
                Label(product.categoryName, systemImage: "tag.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(product.sellingPrice.idr)
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.orange)
            }

            Text(product.description ?? "Belum ada deskripsi produk.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct ProductFormView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: ProductViewModel
    @State private var code = ""
    @State private var name = ""
    @State private var categoryID = 0
    @State private var price = ""
    @State private var description = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Tambah Produk").font(.title2.bold())
                    Text("Produk baru langsung tersedia di katalog.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(24)

            Divider()

            Form {
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
                TextField("Kode produk", text: $code)
                TextField("Nama produk", text: $name)
                Picker("Kategori", selection: $categoryID) {
                    Text("Pilih kategori").tag(0)
                    ForEach(viewModel.categories) { category in
                        Text(category.name).tag(category.id)
                    }
                }
                TextField("Harga jual", text: $price)
                TextField("Deskripsi", text: $description, axis: .vertical)
                    .lineLimit(3...5)
            }
            .formStyle(.grouped)
            .padding(10)

            Divider()
            HStack {
                Button("Batal") { dismiss() }
                Spacer()
                Button(isSaving ? "Menyimpan..." : "Simpan Produk") {
                    Task { await save() }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.orange)
                .disabled(!isValid || isSaving)
            }
            .padding(20)
        }
        .frame(width: 520, height: 500)
        .onAppear {
            categoryID = viewModel.categories.first?.id ?? 0
        }
    }

    private var isValid: Bool {
        !code.trimmingCharacters(in: .whitespaces).isEmpty
            && !name.trimmingCharacters(in: .whitespaces).isEmpty
            && categoryID != 0
            && (Double(price) ?? 0) > 0
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await viewModel.create(
                CreateProductRequest(
                    code: code,
                    name: name,
                    categoryId: categoryID,
                    sellingPrice: Double(price) ?? 0,
                    description: description.isEmpty ? nil : description
                )
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
