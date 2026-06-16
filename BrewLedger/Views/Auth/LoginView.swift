import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var session: SessionManager
    @StateObject private var viewModel = LoginViewModel()

    var body: some View {
        HStack(spacing: 0) {
            brandPanel
            loginForm
        }
        .frame(width: 820, height: 500)
        .background(AppTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.large))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.large)
                .stroke(AppTheme.border)
        )
        .shadow(color: .black.opacity(0.10), radius: 24, y: 12)
        .frame(minWidth: 980, minHeight: 640)
        .background(AppTheme.background)
    }

    private var brandPanel: some View {
        VStack(alignment: .leading, spacing: 28) {
            HStack(spacing: 12) {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.16))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))

                VStack(alignment: .leading, spacing: 2) {
                    Text("BrewLedger")
                        .font(.title2.bold())
                    Text("Coffee operations platform")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Operasional kedai,\ndalam satu tempat.")
                    .font(.system(size: 30, weight: .bold))
                    .lineSpacing(3)
                Text("Pantau penjualan, inventori, pembelian, dan laporan dengan alur kerja yang terhubung.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                    .lineSpacing(4)
            }

            VStack(alignment: .leading, spacing: 14) {
                LoginFeatureRow(icon: "chart.bar.xaxis", text: "Insight penjualan real-time")
                LoginFeatureRow(icon: "shippingbox", text: "Kontrol stok dan pembelian")
                LoginFeatureRow(icon: "lock.shield", text: "Akses aman berbasis peran")
            }

            Spacer()

            Text("BrewLedger 1.0")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
        }
        .foregroundStyle(.white)
        .padding(36)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(AppTheme.accent)
    }

    private var loginForm: some View {
        VStack(alignment: .leading, spacing: 22) {
            Spacer()

            VStack(alignment: .leading, spacing: 5) {
                Text("Masuk")
                    .font(.system(size: 28, weight: .bold))
                Text("Gunakan akun BrewLedger Anda untuk melanjutkan.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 14) {
                LabeledContent("Username") {
                    TextField("Masukkan username", text: $viewModel.username)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.large)
                        .frame(width: 250)
                        .disabled(viewModel.isLoading)
                }

                LabeledContent("Password") {
                    SecureField("Masukkan password", text: $viewModel.password)
                        .textFieldStyle(.roundedBorder)
                        .controlSize(.large)
                        .frame(width: 250)
                        .disabled(viewModel.isLoading)
                }
            }

            if let error = viewModel.errorMessage {
                Label(error, systemImage: "exclamationmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                Task {
                    await viewModel.login(session: session)
                }
            } label: {
                HStack(spacing: 8) {
                    if viewModel.isLoading {
                        ProgressView()
                            .controlSize(.small)
                            .tint(.white)
                    }
                    Text(viewModel.isLoading ? "Memverifikasi..." : "Masuk")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 42)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.accent)
            .disabled(viewModel.isLoading)
            .keyboardShortcut(.defaultAction)

            Spacer()
        }
        .padding(40)
        .frame(width: 410)
        .frame(maxHeight: .infinity)
    }
}

private struct LoginFeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        Label(text, systemImage: icon)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.white.opacity(0.9))
    }
}

struct LoginView_Previews: PreviewProvider {
    static var previews: some View {
        LoginView()
            .environmentObject(SessionManager())
    }
}
