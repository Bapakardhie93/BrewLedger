import SwiftUI

struct ActiveUserProfileView: View {
    let user: UserResponse?
    let isLoading: Bool
    var errorMessage: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading && user == nil {
                    ProgressView().controlSize(.small)
                } else {
                    Text(user?.fullName.initials ?? "?")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(AppTheme.accent)
                        .clipShape(Circle())
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(user?.fullName ?? "Profil pengguna")
                        .font(.caption.weight(.semibold))
                    HStack(spacing: 5) {
                        Text(subtitle)
                        if let isOnline = user?.isOnline {
                            Circle()
                                .fill(isOnline ? Color.green : Color.gray)
                                .frame(width: 6, height: 6)
                            Text(isOnline ? "Online" : "Offline")
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.primary.opacity(0.045))
            .clipShape(RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(.plain)
    }

    private var subtitle: String {
        if let user {
            return user.normalizedRole.capitalized
        }
        if isLoading {
            return "Memuat..."
        }
        if let errorMessage {
            return errorMessage
        }
        return "Profil belum dimuat"
    }
}

struct UserDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let userID: Int
    let fallback: UserResponse?
    @State private var user: UserResponse?
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(title: "Detail Pengguna", subtitle: "Profil dan status akun")
            Divider()

            Group {
                if let user {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 14) {
                            Text(user.fullName.initials)
                                .font(.title2.bold())
                                .foregroundStyle(.white)
                                .frame(width: 58, height: 58)
                                .background(AppTheme.accent)
                                .clipShape(Circle())
                            VStack(alignment: .leading, spacing: 4) {
                                Text(user.fullName).font(.title3.bold())
                                Text("@\(user.username)").foregroundStyle(.secondary)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 6) {
                                StatusPill(
                                    text: user.active ? "Aktif" : "Nonaktif",
                                    color: user.active ? .green : .red
                                )
                                if let isOnline = user.isOnline {
                                    StatusPill(
                                        text: isOnline ? "Online" : "Offline",
                                        color: isOnline ? .green : .gray
                                    )
                                }
                            }
                        }
                        ProfileDetailTile(title: "Role", value: user.normalizedRole)
                        ProfileDetailTile(title: "Nomor WhatsApp/Telepon", value: user.phoneNumber ?? "-")
                        ProfileDetailTile(
                            title: "Aktivitas Terakhir",
                            value: user.lastActivity?.apiDisplayDate ?? "-"
                        )
                    }
                    .padding(24)
                } else if let errorMessage {
                    ErrorCard(message: errorMessage) { Task { await load() } }
                        .padding(24)
                } else {
                    ProgressView("Memuat profil...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(width: 500, height: 470)
        .task { await load() }
    }

    private func load() async {
        user = fallback
        do {
            user = try await UserService.shared.getUserById(id: userID)
        } catch {
            if user == nil { errorMessage = error.localizedDescription }
        }
    }
}

private struct ProfileDetailTile: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.body.weight(.medium))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 10))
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
