import SwiftUI

enum AppTheme {
    static let accent = Color(red: 0.96, green: 0.34, blue: 0.08)
    static let orange = accent
    static let red = Color(red: 0.91, green: 0.16, blue: 0.12)
    static let amber = Color(red: 1.0, green: 0.66, blue: 0.10)
    static let green = Color(red: 0.16, green: 0.72, blue: 0.43)
    static let blue = Color(red: 0.16, green: 0.52, blue: 0.96)
    static let background = Color(nsColor: .windowBackgroundColor)
    static let card = Color(nsColor: .controlBackgroundColor)
    static let sidebar = Color(nsColor: .underPageBackgroundColor)
    static let elevatedCard = Color.primary.opacity(0.035)
    static let border = Color.primary.opacity(0.075)
    static let accentSoft = accent.opacity(0.12)

    enum Radius {
        static let small: CGFloat = 10
        static let medium: CGFloat = 15
        static let large: CGFloat = 20
    }

    enum Spacing {
        static let compact: CGFloat = 8
        static let regular: CGFloat = 16
        static let section: CGFloat = 24
        static let page: CGFloat = 28
    }
}

struct ModernPage<Content: View, Actions: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let actions: Actions
    @ViewBuilder let content: Content

    init(
        title: String,
        subtitle: String,
        @ViewBuilder actions: () -> Actions,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.actions = actions()
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Spacing.section) {
                HStack(alignment: .top, spacing: 16) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(title)
                            .font(.system(size: 26, weight: .bold))
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    actions
                }
                content
            }
            .padding(AppTheme.Spacing.page)
            .frame(maxWidth: 1380)
            .frame(maxWidth: .infinity)
        }
        .background(AppTheme.background)
    }
}

struct ModernCard<Content: View>: View {
    var title: String?
    var subtitle: String?
    @ViewBuilder let content: Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            if let title {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            ZStack {
                AppTheme.card
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.018),
                        .clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.medium))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.medium)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.035), radius: 8, y: 3)
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        ModernCard {
            HStack(spacing: 13) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 38, height: 38)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
                VStack(alignment: .leading, spacing: 3) {
                    Text(value).font(.system(size: 22, weight: .bold))
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct SearchField: View {
    let prompt: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(Color.primary.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}

struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }
}

struct LoadingCard: View {
    let text: String

    var body: some View {
        ModernCard {
            HStack(spacing: 12) {
                ProgressView()
                Text(text).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 180)
        }
    }
}

struct ErrorCard: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        ModernCard {
            VStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title)
                    .foregroundStyle(.orange)
                Text(message)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                Button("Coba Lagi", action: retry)
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.orange)
            }
            .frame(maxWidth: .infinity, minHeight: 180)
        }
    }
}

struct EmptyCard: View {
    let title: String
    let message: String
    let icon: String

    var body: some View {
        ModernCard {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
                Text(title).font(.headline)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 180)
        }
    }
}

struct PrimaryActionLabel: View {
    let title: String
    let icon: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 15)
            .frame(height: 38)
            .background(AppTheme.accent)
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
    }
}

struct SheetFormHeader: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let subtitle: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.title2.bold())
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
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
    }
}

struct SheetFormFooter: View {
    @Environment(\.dismiss) private var dismiss
    let isSaving: Bool
    let isValid: Bool
    let saveTitle: String
    let save: () -> Void

    var body: some View {
        HStack {
            Button("Batal") { dismiss() }
            Spacer()
            Button(isSaving ? "Menyimpan..." : saveTitle, action: save)
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.orange)
                .disabled(!isValid || isSaving)
        }
        .padding(20)
    }
}

extension Double {
    var idr: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "IDR"
        formatter.currencySymbol = "Rp "
        formatter.maximumFractionDigits = 0
        formatter.locale = Locale(identifier: "id_ID")
        return formatter.string(from: NSNumber(value: self)) ?? "Rp 0"
    }

    var tidyNumber: String {
        truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", self)
            : String(format: "%.1f", self)
    }
}

extension String {
    var normalizedRoleName: String {
        replacingOccurrences(of: "ROLE_", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
    }

    var normalizedIdentity: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    var apiDisplayDate: String {
        apiDate?.formatted(date: .abbreviated, time: .shortened) ?? self
    }

    private var apiDate: Date? {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: self) { return date }
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: self) { return date }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for format in ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: self) { return date }
        }
        return nil
    }
}
