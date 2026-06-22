import SwiftUI

enum AppTheme {
    static let accent = Color(red: 0.91, green: 0.29, blue: 0.10)
    static let orange = accent
    static let red = Color(red: 0.79, green: 0.16, blue: 0.12)
    static let amber = Color(red: 0.96, green: 0.60, blue: 0.16)
    static let green = Color(red: 0.12, green: 0.62, blue: 0.38)
    static let blue = Color(red: 0.10, green: 0.36, blue: 0.82)
    static let teal = Color(red: 0.05, green: 0.55, blue: 0.58)
    static let plum = Color(red: 0.43, green: 0.22, blue: 0.57)
    static let ink = Color.primary
    static let espresso = Color(red: 0.07, green: 0.055, blue: 0.048)
    static let charcoal = Color(red: 0.12, green: 0.13, blue: 0.14)
    static let cream = Color(red: 0.985, green: 0.965, blue: 0.925)
    static let paper = Color(nsColor: .controlBackgroundColor)
    static let surface = Color(nsColor: .windowBackgroundColor)
    static let background = Color(nsColor: .windowBackgroundColor)
    static let card = Color(nsColor: .controlBackgroundColor)
    static let sidebar = Color(nsColor: .underPageBackgroundColor)
    static let elevatedCard = Color.black.opacity(0.035)
    static let border = Color.black.opacity(0.08)
    static let accentSoft = accent.opacity(0.10)
    static let softShadow = Color.black.opacity(0.07)
    static let glassStroke = Color.black.opacity(0.08)
    static let darkGlass = Color.white.opacity(0.86)

    enum Radius {
        static let small: CGFloat = 8
        static let medium: CGFloat = 8
        static let large: CGFloat = 12
    }

    enum Spacing {
        static let compact: CGFloat = 8
        static let regular: CGFloat = 16
        static let section: CGFloat = 24
        static let page: CGFloat = 28
    }

    enum Typography {
        static func display(_ size: CGFloat) -> Font {
            .system(size: size, weight: .bold, design: .rounded)
        }

        static func title(_ size: CGFloat) -> Font {
            .system(size: size, weight: .semibold, design: .rounded)
        }

        static func label(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
            .system(size: size, weight: weight, design: .default)
        }
    }
}

struct AppBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @State private var animate = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: baseColors,
                startPoint: animate ? .topTrailing : .topLeading,
                endPoint: animate ? .bottomLeading : .bottomTrailing
            )

            Canvas { context, size in
                drawGrid(in: &context, size: size)
                drawStaticRibbon(
                    in: &context,
                    size: size,
                    y: size.height * 0.20,
                    amplitude: 28,
                    color: AppTheme.accent.opacity(colorScheme == .dark ? 0.12 : 0.060),
                    phase: 0.0
                )
                drawStaticRibbon(
                    in: &context,
                    size: size,
                    y: size.height * 0.58,
                    amplitude: 36,
                    color: AppTheme.teal.opacity(colorScheme == .dark ? 0.09 : 0.045),
                    phase: 1.6
                )
                drawGlow(
                    in: &context,
                    size: size,
                    center: CGPoint(x: size.width * 0.18, y: size.height * 0.72),
                    radius: 250,
                    color: AppTheme.accent.opacity(colorScheme == .dark ? 0.16 : 0.10)
                )
                drawGlow(
                    in: &context,
                    size: size,
                    center: CGPoint(x: size.width * 0.82, y: size.height * 0.30),
                    radius: 220,
                    color: AppTheme.blue.opacity(colorScheme == .dark ? 0.10 : 0.055)
                )
            }
            .blur(radius: 6)
            .opacity(animate ? 0.92 : 0.68)

            LinearGradient(
                colors: sheenColors,
                startPoint: animate ? .topLeading : .bottomLeading,
                endPoint: animate ? .bottomTrailing : .topTrailing
            )
        }
        .ignoresSafeArea()
        .onAppear {
            withAnimation(.easeInOut(duration: 12).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }

    private var baseColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.055, green: 0.050, blue: 0.048),
                Color(red: 0.105, green: 0.088, blue: 0.078),
                Color(red: 0.065, green: 0.070, blue: 0.082)
            ]
        }
        return [
            AppTheme.cream,
            Color(red: 0.975, green: 0.985, blue: 0.978),
            Color(red: 0.935, green: 0.948, blue: 0.960)
        ]
    }

    private var sheenColors: [Color] {
        if colorScheme == .dark {
            return [
                Color.white.opacity(0.035),
                .clear,
                Color.black.opacity(0.14)
            ]
        }
        return [
            Color.white.opacity(0.42),
            .clear,
            AppTheme.accent.opacity(0.025)
        ]
    }

    private func drawStaticRibbon(
        in context: inout GraphicsContext,
        size: CGSize,
        y: CGFloat,
        amplitude: CGFloat,
        color: Color,
        phase: Double
    ) {
        var path = Path()
        let width = max(size.width, 1)
        let height = max(size.height, 1)
        let baseline = y

        path.move(to: CGPoint(x: -40, y: baseline))
        for step in stride(from: -40.0, through: Double(width + 40), by: 56) {
            let x = CGFloat(step)
            let progress = step / Double(width)
            let wave = sin(progress * .pi * 2.4 + phase)
            path.addLine(to: CGPoint(x: x, y: baseline + CGFloat(wave) * amplitude))
        }
        path.addLine(to: CGPoint(x: width + 40, y: height + 80))
        path.addLine(to: CGPoint(x: -40, y: height + 80))
        path.closeSubpath()

        context.fill(path, with: .color(color))
    }

    private func drawGrid(in context: inout GraphicsContext, size: CGSize) {
        let spacing: CGFloat = 56
        let alpha = colorScheme == .dark ? 0.040 : 0.032
        var path = Path()

        for x in stride(from: -spacing, through: size.width + spacing, by: spacing) {
            path.move(to: CGPoint(x: x, y: -20))
            path.addLine(to: CGPoint(x: x - 56, y: size.height + 20))
        }

        for y in stride(from: -spacing, through: size.height + spacing, by: spacing) {
            path.move(to: CGPoint(x: -20, y: y))
            path.addLine(to: CGPoint(x: size.width + 20, y: y))
        }

        context.stroke(path, with: .color(AppTheme.accent.opacity(alpha)), lineWidth: 0.7)
    }

    private func drawGlow(
        in context: inout GraphicsContext,
        size: CGSize,
        center: CGPoint,
        radius: CGFloat,
        color: Color
    ) {
        let rect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )

        context.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(colors: [color, .clear]),
                center: center,
                startRadius: 10,
                endRadius: radius
            )
        )
    }
}

struct ModernPage<Content: View, Actions: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let actions: Actions
    @ViewBuilder let content: Content
    @State private var didAppear = false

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
                            .font(AppTheme.Typography.display(28))
                            .foregroundStyle(AppTheme.ink)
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
            .opacity(didAppear ? 1 : 0)
            .offset(y: didAppear ? 0 : 10)
        }
        .background(AppBackground())
        .scrollIndicators(.hidden)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.88)) {
                didAppear = true
            }
        }
    }
}

struct ModernCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    var title: String?
    var subtitle: String?
    @ViewBuilder let content: Content
    @State private var isHovering = false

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
                cardFill
                LinearGradient(
                    colors: [
                        Color.white.opacity(colorScheme == .dark ? 0.055 : 0.44),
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
                .stroke(
                    LinearGradient(
                        colors: [
                            cardBorder,
                            AppTheme.accent.opacity(isHovering ? 0.24 : 0.08),
                            cardBorder
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .overlay(alignment: .topLeading) {
            LinearGradient(
                colors: [.clear, Color.white.opacity(colorScheme == .dark ? 0.10 : 0.42), .clear],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: 150, height: 1.5)
            .offset(x: isHovering ? 180 : -130)
            .opacity(isHovering ? 0.85 : 0)
        }
        .shadow(color: shadowColor, radius: isHovering ? 20 : 10, y: isHovering ? 10 : 5)
        .scaleEffect(isHovering ? 1.004 : 1)
        .offset(y: isHovering ? -1 : 0)
        .animation(.spring(response: 0.34, dampingFraction: 0.78), value: isHovering)
        .onHover { isHovering = $0 }
    }

    private var cardFill: Color {
        colorScheme == .dark
            ? Color(red: 0.095, green: 0.095, blue: 0.098).opacity(0.97)
            : AppTheme.paper
    }

    private var shadowColor: Color {
        colorScheme == .dark
            ? Color.black.opacity(0.34)
            : Color.black.opacity(0.075)
    }

    private var cardBorder: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.10)
            : AppTheme.border
    }
}

struct GlassCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    var title: String?
    var subtitle: String?
    var tint: Color = AppTheme.accent
    var minHeight: CGFloat?
    @ViewBuilder let content: Content
    @State private var isHovering = false

    init(
        title: String? = nil,
        subtitle: String? = nil,
        tint: Color = AppTheme.accent,
        minHeight: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.tint = tint
        self.minHeight = minHeight
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(AppTheme.Typography.label(14, weight: .bold))
                        .foregroundStyle(AppTheme.ink)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        .background(
            ZStack {
                colorScheme == .dark
                    ? Color(red: 0.120, green: 0.105, blue: 0.096).opacity(0.96)
                    : AppTheme.paper
                LinearGradient(
                    colors: [
                        tint.opacity(colorScheme == .dark ? 0.18 : 0.085),
                        Color.white.opacity(colorScheme == .dark ? 0.050 : 0.48),
                        .clear
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.large))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.large)
                .stroke(
                    LinearGradient(
                        colors: [
                            tint.opacity(isHovering ? 0.30 : 0.12),
                            cardBorder,
                            Color.white.opacity(colorScheme == .dark ? 0.08 : 0.54)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(tint.opacity(colorScheme == .dark ? 0.14 : 0.10))
                .frame(width: 74, height: 74)
                .blur(radius: 18)
                .offset(x: isHovering ? 18 : 28, y: isHovering ? -30 : -38)
                .allowsHitTesting(false)
        }
        .shadow(color: tint.opacity(colorScheme == .dark ? 0.14 : 0.10), radius: isHovering ? 22 : 12, y: isHovering ? 11 : 6)
        .scaleEffect(isHovering ? 1.004 : 1)
        .offset(y: isHovering ? -1 : 0)
        .animation(.spring(response: 0.34, dampingFraction: 0.78), value: isHovering)
        .onHover { isHovering = $0 }
    }

    private var cardBorder: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.10)
            : AppTheme.border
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
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 40, height: 40)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
                VStack(alignment: .leading, spacing: 3) {
                    Text(value).font(AppTheme.Typography.title(22))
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
        .frame(height: 40)
        .background(AppTheme.elevatedCard)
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
            .clipShape(RoundedRectangle(cornerRadius: 7))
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
            .frame(height: 40)
            .background(
                LinearGradient(
                    colors: [AppTheme.accent, AppTheme.red],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
            .shadow(color: AppTheme.accent.opacity(0.24), radius: 10, y: 5)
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
            Button(action: save) {
                HStack(spacing: 8) {
                    if isSaving {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Text(isSaving ? "Menyimpan..." : saveTitle)
                }
            }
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
