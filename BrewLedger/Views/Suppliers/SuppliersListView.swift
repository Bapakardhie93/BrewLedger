import SwiftUI

struct SuppliersListView: View {
    @StateObject private var viewModel = SupplierViewModel()
    @EnvironmentObject private var session: SessionManager
    @State private var searchText = ""
    @State private var showingCreate = false

    private var canCreate: Bool {
        ["ADMIN", "ROLE_ADMIN", "MANAGEMENT", "ROLE_MANAGEMENT"].contains(session.role)
    }

    private var filteredSuppliers: [SupplierResponse] {
        viewModel.suppliers.filter { supplier in
            searchText.isEmpty
                || supplier.name.localizedCaseInsensitiveContains(searchText)
                || (supplier.contactPerson?.localizedCaseInsensitiveContains(searchText) ?? false)
                || (supplier.address?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    var body: some View {
        ModernPage(
            title: "Supplier",
            subtitle: "Direktori mitra pemasok BrewLedger"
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
                        PrimaryActionLabel(title: "Tambah Supplier", icon: "plus")
                    }
                    .buttonStyle(.plain)
                }
            }
        } content: {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 220), spacing: 14)],
                spacing: 14
            ) {
                StatTile(
                    title: "Total Supplier",
                    value: "\(viewModel.suppliers.count)",
                    icon: "person.3.fill",
                    tint: .blue
                )
                StatTile(
                    title: "Supplier Aktif",
                    value: "\(viewModel.suppliers.filter(\.active).count)",
                    icon: "checkmark.seal.fill",
                    tint: .green
                )
            }

            ModernCard {
                SearchField(prompt: "Cari supplier, kontak, atau alamat", text: $searchText)
            }

            content
        }
        .task { await viewModel.load() }
        .sheet(isPresented: $showingCreate) {
            SupplierFormView(viewModel: viewModel)
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.suppliers.isEmpty {
            LoadingCard(text: "Memuat supplier...")
        } else if let error = viewModel.errorMessage, viewModel.suppliers.isEmpty {
            ErrorCard(message: error) { Task { await viewModel.load() } }
        } else if filteredSuppliers.isEmpty {
            EmptyCard(
                title: "Supplier tidak ditemukan",
                message: "Belum ada supplier yang cocok.",
                icon: "person.3"
            )
        } else {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 300, maximum: 430), spacing: 14)],
                spacing: 14
            ) {
                ForEach(filteredSuppliers) { supplier in
                    SupplierCard(supplier: supplier)
                }
            }
        }
    }
}

private struct SupplierCard: View {
    let supplier: SupplierResponse

    var body: some View {
        ModernCard {
            HStack {
                Image(systemName: "building.2.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
                    .frame(width: 46, height: 46)
                    .background(Color.blue.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                VStack(alignment: .leading, spacing: 3) {
                    Text(supplier.name).font(.headline)
                    Text(supplier.contactPerson ?? "Belum ada PIC")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(text: supplier.active ? "Aktif" : "Nonaktif", color: supplier.active ? .green : .gray)
            }

            Divider()
            SupplierInfo(icon: "phone.fill", text: supplier.phone ?? "-")
            SupplierInfo(icon: "envelope.fill", text: supplier.email ?? "-")
            SupplierInfo(icon: "mappin.and.ellipse", text: supplier.address ?? "-")
        }
    }
}

private struct SupplierInfo: View {
    let icon: String
    let text: String

    var body: some View {
        Label(text, systemImage: icon)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }
}

private struct SupplierFormView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: SupplierViewModel
    @State private var name = ""
    @State private var contactPerson = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var address = ""
    @State private var isSaving = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(title: "Tambah Supplier", subtitle: "Hanya nama supplier yang wajib")
            Divider()
            Form {
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
                TextField("Nama supplier", text: $name)
                TextField("Nama PIC", text: $contactPerson)
                TextField("Nomor telepon", text: $phone)
                TextField("Email", text: $email)
                TextField("Alamat", text: $address, axis: .vertical)
                    .lineLimit(2...4)
            }
            .formStyle(.grouped)
            .padding(10)
            Divider()
            SheetFormFooter(
                isSaving: isSaving,
                isValid: !name.trimmingCharacters(in: .whitespaces).isEmpty,
                saveTitle: "Simpan Supplier",
                save: { Task { await save() } }
            )
        }
        .frame(width: 520, height: 510)
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }
        do {
            try await viewModel.create(
                CreateSupplierRequest(
                    name: name,
                    contactPerson: contactPerson.nilIfEmpty,
                    phone: phone.nilIfEmpty,
                    email: email.nilIfEmpty,
                    address: address.nilIfEmpty
                )
            )
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private extension String {
    var nilIfEmpty: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
