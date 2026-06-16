import SwiftUI

struct UserManagementView: View {
    @StateObject private var viewModel = UserViewModel()
    @State private var showingCreateForm = false
    @State private var editingUser: UserResponse?
    @State private var pendingDeletion: UserResponse?
    @State private var searchText = ""
    @State private var roleFilter = "Semua"
    @EnvironmentObject private var session: SessionManager
    @State private var detailUser: UserResponse?

    private var canManage: Bool { session.normalizedRole == "MANAGEMENT" }

    private var filteredUsers: [UserResponse] {
        viewModel.users.filter { user in
            let matchesSearch = searchText.isEmpty
                || user.fullName.localizedCaseInsensitiveContains(searchText)
                || user.username.localizedCaseInsensitiveContains(searchText)
            let matchesRole = roleFilter == "Semua" || user.role.name == roleFilter
            return matchesSearch && matchesRole
        }
    }

    var body: some View {
        ModernPage(
            title: "Manajemen User",
            subtitle: "Atur akun, role, dan akses pengguna sistem"
        ) {
            HStack {
                Button {
                    Task { await viewModel.fetchUsers() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)

                if canManage {
                    Button {
                        showingCreateForm = true
                    } label: {
                        PrimaryActionLabel(title: "Tambah User", icon: "person.badge.plus")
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
                    title: "Total User",
                    value: "\(viewModel.users.count)",
                    icon: "person.2.fill",
                    tint: .blue
                )
                StatTile(
                    title: "User Aktif",
                    value: "\(viewModel.users.filter(\.active).count)",
                    icon: "checkmark.shield.fill",
                    tint: .green
                )
                StatTile(
                    title: "Perlu Ganti Password",
                    value: "\(viewModel.users.filter(\.mustChangePassword).count)",
                    icon: "key.fill",
                    tint: .orange
                )
            }

            ModernCard {
                HStack(spacing: 12) {
                    SearchField(prompt: "Cari nama atau username", text: $searchText)
                    Picker("Role", selection: $roleFilter) {
                        Text("Semua").tag("Semua")
                        ForEach(["ADMIN", "MANAGEMENT", "GUDANG", "KASIR"], id: \.self) {
                            Text($0).tag($0)
                        }
                    }
                    .frame(width: 180)
                }
            }

            content
        }
        .task { await viewModel.fetchUsers() }
        .sheet(isPresented: $showingCreateForm) {
            UserFormView(user: nil, viewModel: viewModel)
        }
        .sheet(item: $editingUser) { user in
            UserFormView(user: user, viewModel: viewModel)
        }
        .sheet(item: $detailUser) { user in
            UserDetailSheet(userID: user.id, fallback: user)
        }
        .confirmationDialog(
            "Hapus pengguna?",
            isPresented: Binding(
                get: { pendingDeletion != nil },
                set: { if !$0 { pendingDeletion = nil } }
            )
        ) {
            Button("Hapus", role: .destructive) {
                if let user = pendingDeletion {
                    Task { await viewModel.deleteUser(id: user.id) }
                }
                pendingDeletion = nil
            }
            Button("Batal", role: .cancel) { pendingDeletion = nil }
        } message: {
            Text("Akun \(pendingDeletion?.username ?? "") akan dihapus permanen.")
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.users.isEmpty {
            LoadingCard(text: "Memuat pengguna...")
        } else if let error = viewModel.errorMessage, viewModel.users.isEmpty {
            ErrorCard(message: error) { Task { await viewModel.fetchUsers() } }
        } else if filteredUsers.isEmpty {
            EmptyCard(
                title: "Pengguna tidak ditemukan",
                message: "Coba ubah pencarian atau filter role.",
                icon: "person.crop.circle.badge.questionmark"
            )
        } else {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 340, maximum: 500), spacing: 14)],
                spacing: 14
            ) {
                ForEach(filteredUsers) { user in
                    UserCard(
                        user: user,
                        canManage: canManage,
                        detail: { detailUser = user },
                        edit: { editingUser = user },
                        toggle: {
                            Task { await viewModel.toggleUserStatus(user: user) }
                        },
                        delete: { pendingDeletion = user }
                    )
                }
            }
        }
    }
}

private struct UserCard: View {
    let user: UserResponse
    let canManage: Bool
    let detail: () -> Void
    let edit: () -> Void
    let toggle: () -> Void
    let delete: () -> Void

    var body: some View {
        ModernCard {
            HStack(alignment: .top, spacing: 13) {
                Text(user.fullName.initials)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(
                        LinearGradient(
                            colors: [AppTheme.orange, AppTheme.red],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(user.fullName).font(.headline)
                    Text("@\(user.username)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(text: user.active ? "Aktif" : "Nonaktif", color: user.active ? .green : .red)
            }

            HStack {
                Label(user.role.name, systemImage: "person.text.rectangle")
                    .font(.caption)
                Spacer()
                if user.mustChangePassword {
                    StatusPill(text: "Ganti Password", color: .orange)
                }
            }

            Label(user.phoneNumber ?? "Nomor WhatsApp belum diisi", systemImage: "phone.fill")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Label(
                    user.lastLogin?.apiDisplayDate ?? "Belum pernah login",
                    systemImage: "clock"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                Spacer()
                Button("Detail", systemImage: "person.text.rectangle", action: detail)
                    .buttonStyle(.borderless)
                if canManage {
                    Menu {
                        Button("Edit", systemImage: "pencil", action: edit)
                        Button(
                            user.active ? "Nonaktifkan" : "Aktifkan",
                            systemImage: user.active ? "person.slash" : "person.badge.checkmark",
                            action: toggle
                        )
                        Divider()
                        Button("Hapus", systemImage: "trash", role: .destructive, action: delete)
                    } label: {
                        Image(systemName: "ellipsis")
                            .frame(width: 32, height: 28)
                    }
                    .menuStyle(.borderlessButton)
                }
            }
        }
    }
}

private extension String {
    var initials: String {
        split(separator: " ")
            .prefix(2)
            .compactMap(\.first)
            .map(String.init)
            .joined()
            .uppercased()
    }
}
