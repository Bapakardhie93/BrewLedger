import SwiftUI

struct TablesListView: View {
    @StateObject private var viewModel = CafeTableViewModel()
    @EnvironmentObject private var session: SessionManager
    @State private var searchText = ""
    @State private var editingTable: CafeTableResponse?
    @State private var showingCreate = false
    @State private var tableToDelete: CafeTableResponse?

    private var canManage: Bool {
        let role = session.role.replacingOccurrences(of: "ROLE_", with: "")
        return role == "ADMIN" || role == "MANAGEMENT"
    }

    private var filteredTables: [CafeTableResponse] {
        viewModel.tables.filter { table in
            searchText.isEmpty
                || table.number.localizedCaseInsensitiveContains(searchText)
                || table.location.localizedCaseInsensitiveContains(searchText)
                || table.status.title.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ModernPage(
            title: "Manajemen Meja",
            subtitle: "Pantau ketersediaan dan status meja secara langsung"
        ) {
            HStack {
                Button {
                    Task { await viewModel.load() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)

                if canManage {
                    Button { showingCreate = true } label: {
                        PrimaryActionLabel(title: "Tambah Meja", icon: "plus")
                    }
                    .buttonStyle(.plain)
                }
            }
        } content: {
            summary

            ModernCard {
                SearchField(prompt: "Cari nomor, lokasi, atau status meja", text: $searchText)
            }

            content
        }
        .task { await viewModel.load() }
        .sheet(isPresented: $showingCreate) {
            TableFormView(viewModel: viewModel)
        }
        .sheet(item: $editingTable) { table in
            TableFormView(viewModel: viewModel, table: table)
        }
        .alert(
            "Hapus Meja?",
            isPresented: Binding(
                get: { tableToDelete != nil },
                set: { if !$0 { tableToDelete = nil } }
            ),
            presenting: tableToDelete
        ) { table in
            Button("Batal", role: .cancel) {}
            Button("Hapus", role: .destructive) {
                Task {
                    await viewModel.delete(table)
                    tableToDelete = nil
                }
            }
        } message: { table in
            Text("Meja \(table.number) akan dihapus permanen.")
        }
    }

    private var summary: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 180), spacing: 14)],
            spacing: 14
        ) {
            StatTile(
                title: "Total Meja",
                value: "\(viewModel.tables.count)",
                icon: "table.furniture",
                tint: .blue
            )
            StatTile(
                title: "Tersedia",
                value: "\(count(.available))",
                icon: "checkmark.circle.fill",
                tint: .green
            )
            StatTile(
                title: "Terisi",
                value: "\(count(.occupied))",
                icon: "person.2.fill",
                tint: .orange
            )
            StatTile(
                title: "Perlu Dibersihkan",
                value: "\(count(.cleaning))",
                icon: "sparkles",
                tint: .purple
            )
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.tables.isEmpty {
            LoadingCard(text: "Memuat daftar meja...")
        } else if let error = viewModel.errorMessage, viewModel.tables.isEmpty {
            ErrorCard(message: error) { Task { await viewModel.load() } }
        } else if filteredTables.isEmpty {
            EmptyCard(
                title: "Meja tidak ditemukan",
                message: "Belum ada meja yang cocok dengan pencarian.",
                icon: "table.furniture"
            )
        } else {
            if let error = viewModel.errorMessage {
                ErrorCard(message: error) { Task { await viewModel.load() } }
            }

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 260, maximum: 360), spacing: 14)],
                spacing: 14
            ) {
                ForEach(filteredTables) { table in
                    TableCard(
                        table: table,
                        canManage: canManage,
                        isProcessing: viewModel.processingID == table.id,
                        updateStatus: { status in
                            Task { await viewModel.updateStatus(table, status: status) }
                        },
                        edit: { editingTable = table },
                        delete: { tableToDelete = table }
                    )
                }
            }
        }
    }

    private func count(_ status: CafeTableStatus) -> Int {
        viewModel.tables.filter { $0.status == status }.count
    }
}

private struct TableCard: View {
    let table: CafeTableResponse
    let canManage: Bool
    let isProcessing: Bool
    let updateStatus: (CafeTableStatus) -> Void
    let edit: () -> Void
    let delete: () -> Void

    var body: some View {
        ModernCard {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Meja \(table.number)")
                        .font(.title3.bold())
                    Label(table.location, systemImage: "mappin.and.ellipse")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(text: table.status.title, color: table.status.color)
            }

            HStack(spacing: 10) {
                Image(systemName: "person.2.fill")
                    .foregroundStyle(.secondary)
                Text("Kapasitas \(table.capacity) orang")
                    .font(.subheadline.weight(.medium))
            }

            Divider()

            HStack {
                if isProcessing {
                    ProgressView().controlSize(.small)
                } else {
                    Menu {
                        ForEach(CafeTableStatus.allCases) { status in
                            Button {
                                updateStatus(status)
                            } label: {
                                Label(status.title, systemImage: status.icon)
                            }
                            .disabled(status == table.status)
                        }
                    } label: {
                        Label("Ubah Status", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .menuStyle(.borderlessButton)
                }

                Spacer()

                if canManage {
                    Button(action: edit) {
                        Image(systemName: "pencil")
                    }
                    .buttonStyle(.bordered)
                    .help("Edit meja")

                    Button(role: .destructive, action: delete) {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.bordered)
                    .help("Hapus meja")
                }
            }
            .disabled(isProcessing)
        }
    }
}

private struct TableFormView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: CafeTableViewModel
    let table: CafeTableResponse?

    @State private var number: String
    @State private var capacity: Int
    @State private var location: String
    @State private var status: CafeTableStatus
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(viewModel: CafeTableViewModel, table: CafeTableResponse? = nil) {
        self.viewModel = viewModel
        self.table = table
        _number = State(initialValue: table?.number ?? "")
        _capacity = State(initialValue: table?.capacity ?? 2)
        _location = State(initialValue: table?.location ?? "Indoor")
        _status = State(initialValue: table?.status ?? .available)
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(
                title: table == nil ? "Tambah Meja" : "Edit Meja",
                subtitle: "Atur identitas, kapasitas, lokasi, dan status"
            )
            Divider()
            Form {
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
                TextField("Nomor meja", text: $number)
                Stepper("Kapasitas: \(capacity) orang", value: $capacity, in: 1...50)
                TextField("Lokasi", text: $location)
                Picker("Status", selection: $status) {
                    ForEach(CafeTableStatus.allCases) { status in
                        Text(status.title).tag(status)
                    }
                }
            }
            .formStyle(.grouped)
            .padding(10)
            Divider()
            SheetFormFooter(
                isSaving: isSaving,
                isValid: isValid,
                saveTitle: table == nil ? "Simpan Meja" : "Simpan Perubahan",
                save: { Task { await save() } }
            )
        }
        .frame(width: 500, height: 440)
    }

    private var isValid: Bool {
        !number.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && capacity > 0
    }

    private func save() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        let request = CafeTableRequest(
            number: number.trimmingCharacters(in: .whitespacesAndNewlines),
            capacity: capacity,
            location: location.trimmingCharacters(in: .whitespacesAndNewlines),
            status: status
        )

        do {
            if let table {
                try await viewModel.update(id: table.id, request: request)
            } else {
                try await viewModel.create(request)
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private extension CafeTableStatus {
    var color: Color {
        switch self {
        case .available: return .green
        case .occupied: return .orange
        case .reserved: return .blue
        case .cleaning: return .purple
        }
    }

    var icon: String {
        switch self {
        case .available: return "checkmark.circle"
        case .occupied: return "person.2"
        case .reserved: return "calendar"
        case .cleaning: return "sparkles"
        }
    }
}
