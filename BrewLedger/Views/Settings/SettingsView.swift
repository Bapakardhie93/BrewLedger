import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var session: SessionManager
    @AppStorage("appearance_mode") private var appearanceMode = "system"
    @AppStorage("compact_dashboard") private var compactDashboard = false
    @AppStorage("show_inactive_data") private var showInactiveData = true
    @State private var connectionStatus: ConnectionStatus = .idle

    var body: some View {
        ModernPage(
            title: "Pengaturan",
            subtitle: "Preferensi aplikasi, koneksi server, dan sesi"
        ) {
            EmptyView()
        } content: {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 380, maximum: 620), spacing: 16)],
                spacing: 16
            ) {
                appearanceCard
                serverCard
                accountCard
                aboutCard
            }
        }
    }

    private var appearanceCard: some View {
        ModernCard(title: "Tampilan", subtitle: "Atur pengalaman penggunaan aplikasi") {
            VStack(spacing: 15) {
                SettingRow(icon: "circle.lefthalf.filled", title: "Tema", subtitle: "Mengikuti preferensi tampilan aplikasi") {
                    Picker("Tema", selection: $appearanceMode) {
                        Text("Sistem").tag("system")
                        Text("Terang").tag("light")
                        Text("Gelap").tag("dark")
                    }
                    .labelsHidden()
                    .frame(width: 120)
                }
                Divider()
                SettingRow(icon: "rectangle.compress.vertical", title: "Dashboard Ringkas", subtitle: "Kurangi jarak antar komponen") {
                    Toggle("", isOn: $compactDashboard).labelsHidden()
                }
                Divider()
                SettingRow(icon: "eye", title: "Tampilkan Data Nonaktif", subtitle: "Simpan preferensi filter master data") {
                    Toggle("", isOn: $showInactiveData).labelsHidden()
                }
            }
        }
    }

    private var serverCard: some View {
        ModernCard(title: "Koneksi API", subtitle: "Konfigurasi backend BrewLedger") {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: "server.rack")
                        .foregroundStyle(.blue)
                        .frame(width: 36, height: 36)
                        .background(Color.blue.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(Constants.baseURL).font(.subheadline.monospaced())
                        Text("JWT Bearer • application/json")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    connectionBadge
                }

                Button {
                    Task { await testConnection() }
                } label: {
                    Label("Uji Koneksi", systemImage: "bolt.horizontal.circle")
                }
                .buttonStyle(.bordered)
                .disabled(connectionStatus == .testing)
            }
        }
    }

    private var accountCard: some View {
        ModernCard(title: "Sesi Pengguna", subtitle: "Akun yang sedang aktif") {
            VStack(spacing: 16) {
                HStack(spacing: 13) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 38))
                        .foregroundStyle(AppTheme.orange)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(session.role.replacingOccurrences(of: "ROLE_", with: ""))
                            .font(.headline)
                        Text("Token tersimpan pada perangkat ini")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    StatusPill(text: "Aktif", color: .green)
                }

                Button(role: .destructive) {
                    session.logout()
                } label: {
                    Label("Keluar dari BrewLedger", systemImage: "rectangle.portrait.and.arrow.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var aboutCard: some View {
        ModernCard(title: "Tentang", subtitle: "Informasi aplikasi") {
            VStack(spacing: 12) {
                SettingRow(icon: "cup.and.saucer.fill", title: "BrewLedger", subtitle: "Sistem manajemen operasional kedai") {
                    Text("1.0").font(.caption).foregroundStyle(.secondary)
                }
                Divider()
                SettingRow(icon: "lock.shield.fill", title: "Keamanan", subtitle: "Autentikasi JWT dengan masa aktif 24 jam") {
                    EmptyView()
                }
            }
        }
    }

    @ViewBuilder
    private var connectionBadge: some View {
        switch connectionStatus {
        case .idle:
            StatusPill(text: "Belum diuji", color: .gray)
        case .testing:
            ProgressView().controlSize(.small)
        case .connected:
            StatusPill(text: "Terhubung", color: .green)
        case .failed:
            StatusPill(text: "Gagal", color: .red)
        }
    }

    private func testConnection() async {
        connectionStatus = .testing
        do {
            let _: UserResponse = try await NetworkClient.shared.request(endpoint: "/api/auth/me")
            connectionStatus = .connected
        } catch {
            connectionStatus = .failed
        }
    }
}

private enum ConnectionStatus {
    case idle
    case testing
    case connected
    case failed
}

private struct SettingRow<Trailing: View>: View {
    let icon: String
    let title: String
    let subtitle: String
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(AppTheme.orange)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.subheadline.weight(.medium))
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            trailing
        }
    }
}
