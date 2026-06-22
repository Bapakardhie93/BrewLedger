import SwiftUI

struct ContentView: View {
    @State private var selected: SidebarDestination = .dashboard
    @StateObject private var dashboardViewModel = DashboardViewModel()

    @EnvironmentObject private var session: SessionManager
    @AppStorage("appearance_mode") private var appearanceMode = "system"
    @AppStorage("username") private var storedUsername = ""
    @AppStorage("name") private var storedName = ""
    @AppStorage("full_name") private var storedFullName = ""
    @AppStorage("email") private var storedEmail = ""
    @Environment(\.colorScheme) private var colorScheme

    private var destinations: [SidebarDestination] {
        SidebarDestination.allCases.filter { $0.isAvailable(for: session.role) }
    }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 210, ideal: 236, max: 270)
        } detail: {
            selectedContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppTheme.background)
                .id(selected)
                .transition(.opacity.combined(with: .move(edge: .trailing)))
                .animation(.spring(response: 0.42, dampingFraction: 0.86), value: selected)
                .navigationTitle("")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        accountMenu
                    }
                }
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 1120, minHeight: 720)
        .preferredColorScheme(preferredColorScheme)
        .tint(AppTheme.accent)
        .onAppear {
            ensureValidSelection()
        }
        .onChange(of: session.role) {
            ensureValidSelection()
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            brandHeader

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    ForEach(SidebarSection.allCases) { section in
                        let sectionDestinations = destinations.filter { $0.section == section }

                        if !sectionDestinations.isEmpty {
                            VStack(alignment: .leading, spacing: 7) {
                                Text(section.title.uppercased())
                                    .font(AppTheme.Typography.label(10, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 12)

                                ForEach(sectionDestinations) { destination in
                                    SidebarNavigationRow(
                                        destination: destination,
                                        title: destination.title(for: session.role),
                                        isSelected: selected == destination
                                    ) {
                                        withAnimation(.easeOut(duration: 0.18)) {
                                            selected = destination
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 10)
            }
            .scrollIndicators(.hidden)

            userSummary
        }
        .background(
            ZStack {
                sidebarFill
                LinearGradient(
                    colors: [
                        AppTheme.accent.opacity(colorScheme == .dark ? 0.13 : 0.070),
                        .clear,
                        AppTheme.teal.opacity(colorScheme == .dark ? 0.10 : 0.040),
                        AppTheme.blue.opacity(colorScheme == .dark ? 0.08 : 0.030)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .overlay(
            Rectangle()
                .fill(AppTheme.border)
                .frame(width: 1),
            alignment: .trailing
        )
    }

    private var sidebarFill: Color {
        colorScheme == .dark
            ? Color(red: 0.090, green: 0.078, blue: 0.070).opacity(0.98)
            : AppTheme.paper
    }

    private var brandMark: some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppTheme.Radius.large)
                .fill(
                    LinearGradient(
                        colors: [AppTheme.amber, AppTheme.accent, AppTheme.plum],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: AppTheme.Radius.large)
                .stroke(.white.opacity(0.34), lineWidth: 1)
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 42, height: 42)
        .shadow(color: AppTheme.accent.opacity(0.22), radius: 10, y: 7)
        .symbolEffect(.bounce, value: selected)
    }

    private var syncBadge: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(AppTheme.green)
                .frame(width: 6, height: 6)
                .shadow(color: AppTheme.green.opacity(0.45), radius: 4)
            Text("Live")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(AppTheme.accent)
        .padding(.horizontal, 8)
        .frame(height: 22)
        .background(AppTheme.accentSoft)
        .clipShape(RoundedRectangle(cornerRadius: 7))
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(AppTheme.accent.opacity(0.16), lineWidth: 1)
        )
    }

    private var brandHeader: some View {
        HStack(spacing: 12) {
            brandMark

            VStack(alignment: .leading, spacing: 2) {
                Text("BrewLedger")
                    .font(AppTheme.Typography.title(17))
                    .foregroundStyle(AppTheme.ink)
                Text("Coffee ops")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()
            syncBadge
        }
        .padding(.horizontal, 14)
        .padding(.top, 20)
        .padding(.bottom, 16)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [.clear, AppTheme.accent.opacity(0.22), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
                .padding(.horizontal, 14)
        }
    }

    private var userSummary: some View {
        HStack(spacing: 10) {
            Image(systemName: roleIcon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(
                    LinearGradient(
                        colors: [AppTheme.accent, AppTheme.red],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(Circle())
                .shadow(color: AppTheme.accent.opacity(0.18), radius: 8, y: 4)

            VStack(alignment: .leading, spacing: 2) {
                Text(roleDisplayName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
                Text(accountDisplayName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Menu {
                if SidebarDestination.settings.isAvailable(for: session.role) {
                    Button("Pengaturan", systemImage: "gear") {
                        selected = .settings
                    }
                    Divider()
                }
                Button("Keluar", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                    session.logout()
                }
            } label: {
                Image(systemName: "ellipsis")
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(12)
        .background(
            ZStack {
                userSummaryFill
                LinearGradient(
                    colors: [
                        AppTheme.accent.opacity(colorScheme == .dark ? 0.10 : 0.045),
                        AppTheme.teal.opacity(colorScheme == .dark ? 0.08 : 0.030)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.large))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Radius.large)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .padding(.horizontal, 10)
        .padding(.bottom, 12)
    }

    private var userSummaryFill: Color {
        colorScheme == .dark
            ? Color.white.opacity(0.055)
            : AppTheme.surface.opacity(0.75)
    }

    private var accountMenu: some View {
        Menu {
            Text(userDisplayName)
            Text(roleDisplayName)
            Divider()
            if SidebarDestination.settings.isAvailable(for: session.role) {
                Button("Pengaturan", systemImage: "gear") {
                    selected = .settings
                }
            }
            Button("Keluar", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                session.logout()
            }
        } label: {
            HStack(spacing: 9) {
                Image(systemName: roleIcon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.red],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 1) {
                    Text(userDisplayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.ink)
                        .lineLimit(1)
                    Text(session.normalizedRole.capitalized)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: 132, alignment: .leading)

                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.leading, 6)
            .padding(.trailing, 10)
            .frame(height: 42)
            .background(.thinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .shadow(color: AppTheme.softShadow, radius: 10, y: 5)
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Akun \(userDisplayName)")
    }

    @ViewBuilder
    private var selectedContent: some View {
        if !selected.isAvailable(for: session.role) {
            if session.normalizedRole == "GUDANG" {
                WarehouseDashboardView()
            } else {
                DashboardView(viewModel: dashboardViewModel)
            }
        } else {
            switch selected {
            case .dashboard:
                if session.normalizedRole == "GUDANG" {
                    WarehouseDashboardView()
                } else {
                    DashboardView(viewModel: dashboardViewModel)
                }
            case .products:
                if session.normalizedRole == "KASIR" {
                    CashierView()
                } else {
                    ProductsListView()
                }
            case .ingredients:
                IngredientsListView()
            case .suppliers:
                SuppliersListView()
            case .purchaseOrders:
                ApprovalListView()
            case .stockMovements:
                WarehouseStockMovementView()
            case .stockRequests:
                WarehouseStockRequestsView()
            case .shiftManagement:
                ShiftManagementView()
            case .transactions:
                TransactionsListView()
            case .tables:
                TablesListView()
            case .reports:
                ReportsView()
            case .activityLogs:
                ActivityLogsView()
            case .users:
                UserManagementView()
            case .settings:
                SettingsView()
            }
        }
    }

    private var userDisplayName: String {
        let candidates = [storedFullName, storedName, storedUsername, storedEmail]

        guard let value = candidates.first(where: {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }) else {
            return "Pengguna"
        }

        let cleanValue = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleanValue.contains("@")
            ? cleanValue.components(separatedBy: "@").first ?? "Pengguna"
            : cleanValue
    }

    private var accountDisplayName: String {
        userDisplayName == "Pengguna" ? "Akun pengguna" : userDisplayName
    }

    private var roleDisplayName: String {
        switch session.normalizedRole {
        case "ADMIN":
            return "Administrator Sistem"
        case "KASIR":
            return "Kasir Penjualan"
        case "GUDANG":
            return "Petugas Gudang"
        case "MANAGEMENT", "MANAJEMEN":
            return "Manajemen Operasional"
        default:
            return session.normalizedRole.capitalized
        }
    }

    private var roleIcon: String {
        switch session.normalizedRole {
        case "ADMIN":
            return "shield.checkered"
        case "KASIR":
            return "cart.fill"
        case "GUDANG":
            return "shippingbox.fill"
        case "MANAGEMENT", "MANAJEMEN":
            return "chart.bar.xaxis"
        default:
            return "person.fill"
        }
    }

    private var preferredColorScheme: ColorScheme? {
        switch appearanceMode {
        case "light":
            return .light
        case "dark":
            return .dark
        default:
            return nil
        }
    }

    private func ensureValidSelection() {
        if !selected.isAvailable(for: session.role),
           let firstDestination = destinations.first {
            selected = firstDestination
        }
    }
}

private struct SidebarNavigationRow: View {
    let destination: SidebarDestination
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isSelected ? Color.white.opacity(0.18) : AppTheme.accent.opacity(isHovering ? 0.12 : 0.06))
                    Image(systemName: destination.systemImage)
                        .font(.system(size: 13, weight: .semibold))
                }
                .frame(width: 28, height: 28)

                Text(title)
                    .font(AppTheme.Typography.label(13, weight: isSelected ? .bold : .medium))
                    .lineLimit(1)

                Spacer()

                if isSelected {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .foregroundStyle(isSelected ? .white : AppTheme.ink.opacity(isHovering ? 0.92 : 0.70))
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background(
                ZStack {
                    if isSelected {
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.red.opacity(0.92), AppTheme.plum.opacity(0.88)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    } else {
                        AppTheme.elevatedCard.opacity(isHovering ? 1 : 0)
                    }
                    LinearGradient(
                        colors: [.white.opacity(isSelected ? 0.22 : 0), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.small)
                    .stroke(
                        isSelected ? Color.white.opacity(0.18) : AppTheme.border.opacity(isHovering ? 1 : 0),
                        lineWidth: 1
                    )
            )
            .shadow(
                color: isSelected ? AppTheme.accent.opacity(0.28) : .clear,
                radius: 16,
                y: 8
            )
            .overlay(alignment: .leading) {
                if isSelected {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(.white.opacity(0.82))
                        .frame(width: 3, height: 22)
                        .padding(.leading, 3)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .offset(x: isHovering && !isSelected ? 3 : 0)
            .scaleEffect(isSelected ? 1.015 : (isHovering ? 1.008 : 1), anchor: .leading)
            .contentShape(RoundedRectangle(cornerRadius: AppTheme.Radius.small))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .animation(.spring(response: 0.26, dampingFraction: 0.78), value: isHovering)
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: isSelected)
    }
}

private enum SidebarSection: String, CaseIterable, Identifiable {
    case overview
    case operations
    case insights
    case administration

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: return "Ringkasan"
        case .operations: return "Operasional"
        case .insights: return "Insight"
        case .administration: return "Administrasi"
        }
    }
}

private extension SidebarDestination {
    var section: SidebarSection {
        switch self {
        case .dashboard:
            return .overview
        case .products, .ingredients, .suppliers, .purchaseOrders, .stockMovements,
             .stockRequests, .shiftManagement, .transactions, .tables:
            return .operations
        case .reports, .activityLogs:
            return .insights
        case .users, .settings:
            return .administration
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(SessionManager())
    }
}
