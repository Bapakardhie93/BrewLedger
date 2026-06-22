import SwiftUI

struct UserFormView: View {
    @Environment(\.dismiss) private var dismiss
    let user: UserResponse?
    @ObservedObject var viewModel: UserViewModel
    @State private var fullName = ""
    @State private var username = ""
    @State private var password = ""
    @State private var phoneNumber = ""
    @State private var selectedRoleName = "MANAGEMENT"
    @State private var isSaving = false
    @State private var errorMessage: String?

    private let roleDescriptions = [
        "MANAGEMENT": "Dashboard, approval, dan laporan",
        "GUDANG": "Inventori dan purchase order",
        "KASIR": "Katalog dan transaksi POS"
    ]

    private let roleSortOrder = ["MANAGEMENT", "GUDANG", "KASIR"]
    private let documentedRoleIDs = [
        "MANAGEMENT": 1,
        "GUDANG": 2,
        "KASIR": 3
    ]

    init(user: UserResponse?, viewModel: UserViewModel) {
        self.user = user
        self.viewModel = viewModel
        _fullName = State(initialValue: user?.fullName ?? "")
        _username = State(initialValue: user?.username ?? "")
        _phoneNumber = State(initialValue: user?.phoneNumber ?? "")
        let initialRole = user?.normalizedRole ?? "MANAGEMENT"
        _selectedRoleName = State(initialValue: ["MANAGEMENT", "GUDANG", "KASIR"].contains(initialRole) ? initialRole : "MANAGEMENT")
    }

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(
                title: user == nil ? "Tambah Pengguna" : "Edit Pengguna",
                subtitle: user == nil ? "Akun baru wajib mengganti password" : "Perbarui profil dan hak akses"
            )
            Divider()

            Form {
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }

                Section("Informasi Akun") {
                    TextField("Nama lengkap", text: $fullName)
                    TextField("Username", text: $username)
                    SecureField(
                        user == nil ? "Password sementara" : "Password baru (opsional)",
                        text: $password
                    )
                    TextField("Nomor WhatsApp/telepon", text: $phoneNumber)
                }

                Section("Hak Akses") {
                    Picker("Role", selection: $selectedRoleName) {
                        ForEach(roleOptions) { role in
                            VStack(alignment: .leading) {
                                Text(role.name)
                                Text(roleDescription(for: role)).font(.caption)
                            }
                            .tag(role.name)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .padding(10)

            Divider()
            SheetFormFooter(
                isSaving: isSaving,
                isValid: isValid,
                saveTitle: user == nil ? "Buat Pengguna" : "Simpan Perubahan",
                save: { Task { await saveUser() } }
            )
        }
        .frame(width: 540, height: 500)
    }

    private var isValid: Bool {
        !fullName.trimmingCharacters(in: .whitespaces).isEmpty
            && !username.trimmingCharacters(in: .whitespaces).isEmpty
            && !phoneNumber.trimmingCharacters(in: .whitespaces).isEmpty
            && selectedRoleID != nil
            && (user != nil || !password.isEmpty)
    }

    private var selectedRoleID: Int? {
        backendRolesByName[selectedRoleName]?.id ?? documentedRoleIDs[selectedRoleName]
    }

    private var backendRolesByName: [String: RoleResponse] {
        var rolesByName: [String: RoleResponse] = [:]
        for role in viewModel.users.map(\.role) + [user?.role].compactMap({ $0 }) {
            let normalizedName = role.name.normalizedRoleName
            if roleSortOrder.contains(normalizedName) {
                rolesByName[normalizedName] = role
            }
        }
        return rolesByName
    }

    private var roleOptions: [RoleOption] {
        let backendRolesByName = backendRolesByName

        return roleSortOrder.map { roleName in
            RoleOption(
                name: roleName,
                description: backendRolesByName[roleName]?.description ?? roleDescriptions[roleName]
            )
        }
        .sorted { lhs, rhs in
            let lhsIndex = roleSortOrder.firstIndex(of: lhs.name) ?? Int.max
            let rhsIndex = roleSortOrder.firstIndex(of: rhs.name) ?? Int.max
            if lhsIndex == rhsIndex {
                return lhs.name < rhs.name
            }
            return lhsIndex < rhsIndex
        }
    }

    private func roleDescription(for role: RoleOption) -> String {
        if let description = role.description, !description.isEmpty {
            return description
        }
        return "Hak akses pengguna"
    }

    private func saveUser() async {
        guard let roleID = selectedRoleID else {
            errorMessage = "Role \(selectedRoleName) tidak valid."
            return
        }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            if let user {
                _ = try await UserService.shared.updateUser(
                    id: user.id,
                    request: UpdateUserRequest(
                        fullName: fullName,
                        username: username,
                        password: password.isEmpty ? nil : password,
                        roleId: roleID,
                        phoneNumber: phoneNumber
                    )
                )
            } else {
                _ = try await UserService.shared.createUser(
                    request: CreateUserRequest(
                        fullName: fullName,
                        username: username,
                        password: password,
                        roleId: roleID,
                        phoneNumber: phoneNumber
                    )
                )
            }
            await viewModel.fetchUsers()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct RoleOption: Identifiable {
    let name: String
    let description: String?

    var id: String { name }
}
