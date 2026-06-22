import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var session: SessionManager
    @StateObject private var viewModel = LoginViewModel()
    @State private var didAppear = false

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                AppBackground()

                HStack(spacing: 0) {
                    brandPanel
                        .frame(width: min(500, max(430, proxy.size.width * 0.46)))
                    loginForm
                }
                .frame(width: min(1040, proxy.size.width - 96), height: min(620, proxy.size.height - 96))
                .background(Color(red: 0.085, green: 0.082, blue: 0.084).opacity(0.98))
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    .white.opacity(0.22),
                                    AppTheme.accent.opacity(0.30),
                                    .white.opacity(0.055)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                )
                .shadow(color: .black.opacity(0.24), radius: didAppear ? 42 : 22, y: didAppear ? 22 : 10)
                .scaleEffect(didAppear ? 1 : 0.992)
                .opacity(didAppear ? 1 : 0)
                .offset(y: didAppear ? 0 : 10)
            }
        }
        .frame(minWidth: 980, minHeight: 640)
        .onAppear {
            withAnimation(.spring(response: 0.84, dampingFraction: 0.90)) {
                didAppear = true
            }
        }
    }

    private var brandPanel: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack(spacing: 12) {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(.white.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: AppTheme.accent.opacity(0.18), radius: 12, y: 6)

                VStack(alignment: .leading, spacing: 2) {
                    Text("BrewLedger")
                        .font(AppTheme.Typography.title(22))
                    Text("Coffee operations")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.75))
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Kelola kedai lebih rapi.")
                    .font(AppTheme.Typography.display(35))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .offset(y: didAppear ? 0 : 8)
                Text("Pantau penjualan, stok, transaksi, dan laporan dari satu ruang kerja yang tenang.")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.76))
                    .lineSpacing(4)
                    .frame(maxWidth: 350, alignment: .leading)
            }

            VStack(alignment: .leading, spacing: 12) {
                LoginFeatureRow(icon: "chart.bar.xaxis", text: "Insight penjualan harian")
                LoginFeatureRow(icon: "shippingbox", text: "Stok dan pembelian terkendali")
                LoginFeatureRow(icon: "lock.shield", text: "Akses sesuai peran tim")
            }

            LoginSignalPreview()

            Spacer()

            HStack(spacing: 10) {
                LoginMetric(value: "24/7", label: "monitoring")
                LoginMetric(value: "3", label: "role akses")
            }
        }
        .foregroundStyle(.white)
        .padding(38)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.055, green: 0.060, blue: 0.070),
                        Color(red: 0.13, green: 0.16, blue: 0.15),
                        Color(red: 0.28, green: 0.11, blue: 0.07),
                        Color(red: 0.53, green: 0.16, blue: 0.22)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                RadialGradient(
                    colors: [.white.opacity(0.15), .clear],
                    center: .topTrailing,
                    startRadius: 30,
                    endRadius: 360
                )
                VStack(spacing: 16) {
                    ForEach(0..<7, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(.white.opacity(index.isMultiple(of: 2) ? 0.08 : 0.045))
                            .frame(height: 1)
                            .offset(x: CGFloat(index * 4))
                    }
                }
                .rotationEffect(.degrees(-18))
                .offset(x: 42, y: 132)
                Circle()
                    .stroke(.white.opacity(0.10), lineWidth: 16)
                    .frame(width: 190, height: 190)
                    .offset(x: 160, y: -160)
                Circle()
                    .stroke(AppTheme.amber.opacity(0.20), lineWidth: 1)
                    .frame(width: 142, height: 142)
                    .rotationEffect(.degrees(8))
                    .offset(x: 158, y: -158)
            }
        )
    }

    private var loginForm: some View {
        VStack(alignment: .leading, spacing: 22) {
            Spacer()

            VStack(alignment: .leading, spacing: 7) {
                Text("Selamat datang")
                    .font(AppTheme.Typography.display(30))
                    .foregroundStyle(AppTheme.ink)
                Text("Masuk untuk melanjutkan operasional hari ini.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 14) {
                LoginInput(
                    title: "Username",
                    icon: "person.fill",
                    prompt: "Masukkan username",
                    text: $viewModel.username,
                    isSecure: false,
                    isDisabled: viewModel.isLoading
                )

                LoginInput(
                    title: "Password",
                    icon: "lock.fill",
                    prompt: "Masukkan password",
                    text: $viewModel.password,
                    isSecure: true,
                    isDisabled: viewModel.isLoading
                )
            }

            if let error = viewModel.errorMessage {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                    Text(error)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.caption)
                .foregroundStyle(AppTheme.red)
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.red.opacity(0.09))
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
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
                        .font(.headline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 48)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.accent)
            .disabled(viewModel.isLoading)
            .keyboardShortcut(.defaultAction)
            .shadow(color: AppTheme.accent.opacity(viewModel.isLoading ? 0.08 : 0.22), radius: 12, y: 6)

            Spacer()
        }
        .padding(.horizontal, 48)
        .padding(.vertical, 44)
        .frame(maxWidth: .infinity)
        .frame(maxHeight: .infinity)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.105, green: 0.102, blue: 0.104).opacity(0.98),
                    Color(red: 0.075, green: 0.073, blue: 0.076).opacity(0.98)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

private struct LoginFeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        Label(text, systemImage: icon)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(.white.opacity(0.9))
    }
}

private struct LoginSignalPreview: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("SYSTEM PULSE")
                    .font(.caption2.weight(.bold))
                    .tracking(1.2)
                Spacer()
                Circle()
                    .fill(AppTheme.green)
                    .frame(width: 7, height: 7)
                    .shadow(color: AppTheme.green.opacity(0.55), radius: 5)
            }
            HStack(alignment: .bottom, spacing: 7) {
                ForEach(0..<18, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(index.isMultiple(of: 3) ? AppTheme.amber : .white.opacity(0.52))
                        .frame(width: 6, height: CGFloat(16 + ((index * 5) % 28)))
                        .opacity(index.isMultiple(of: 4) ? 0.95 : 0.62)
                }
            }
            .frame(height: 58, alignment: .bottom)
        }
        .padding(14)
        .background(.white.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                .stroke(.white.opacity(0.16), lineWidth: 1)
        )
    }
}

private struct LoginMetric: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.headline.weight(.semibold))
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(.horizontal, 14)
        .frame(height: 58)
        .background(.white.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                .stroke(.white.opacity(0.14), lineWidth: 1)
        )
    }
}

private struct LoginInput: View {
    let title: String
    let icon: String
    let prompt: String
    @Binding var text: String
    let isSecure: Bool
    let isDisabled: Bool
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 18)

                if isSecure {
                    SecureField(prompt, text: $text)
                        .textFieldStyle(.plain)
                        .focused($isFocused)
                } else {
                    TextField(prompt, text: $text)
                        .textFieldStyle(.plain)
                        .focused($isFocused)
                }
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(Color.white.opacity(isFocused ? 0.085 : 0.045))
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                    .stroke(isFocused ? AppTheme.accent.opacity(0.70) : Color.white.opacity(0.070), lineWidth: 1)
            )
            .shadow(color: isFocused ? AppTheme.accent.opacity(0.16) : .clear, radius: 12, y: 6)
            .animation(.easeInOut(duration: 0.22), value: isFocused)
        }
        .disabled(isDisabled)
    }
}

struct LoginView_Previews: PreviewProvider {
    static var previews: some View {
        LoginView()
            .environmentObject(SessionManager())
    }
}
