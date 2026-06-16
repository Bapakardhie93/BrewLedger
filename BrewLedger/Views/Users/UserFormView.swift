import SwiftUI

struct UserFormView: View {
    @Environment(\.dismiss) private var dismiss
    let user: UserResponse?
    @ObservedObject var viewModel: UserViewModel
    @State private var fullName = ""
    @State private var username = ""
    @State private var password = ""
    @State private var phoneNumber = ""
    @State private var roleID = 1
    @State private var isSaving = false
    @State private var errorMessage: String?

    private let roles = [
        (1, "ADMIN", "Akses penuh ke seluruh sistem"),
        (2, "MANAGEMENT", "Dashboard, approval, dan laporan"),
        (3, "GUDANG", "Inventori dan purchase order"),
        (4, "KASIR", "Katalog dan transaksi POS")
    ]

    init(user: UserResponse?, viewModel: UserViewModel) {
        self.user = user
        self.viewModel = viewModel
        _fullName = State(initialValue: user?.fullName ?? "")
        _username = State(initialValue: user?.username ?? "")
        _phoneNumber = State(initialValue: user?.phoneNumber ?? "")
        _roleID = State(initialValue: user?.role.id ?? 1)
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
                    Picker("Role", selection: $roleID) {
                        ForEach(roles, id: \.0) { role in
                            VStack(alignment: .leading) {
                                Text(role.1)
                                Text(role.2).font(.caption)
                            }
                            .tag(role.0)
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
            && (user != nil || !password.isEmpty)
    }

    private func saveUser() async {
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
