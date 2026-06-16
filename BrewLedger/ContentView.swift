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
                .navigationTitle("")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        accountMenu
                    }
                }
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 1080, minHeight: 700)
        .preferredColorScheme(preferredColorScheme)
        .tint(AppTheme.accent)
        .onAppear(perform: ensureValidSelection)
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
                                    .font(.system(size: 10, weight: .bold))
                                    .tracking(1.1)
                                    .foregroundStyle(.tertiary)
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
                .padding(.vertical, 12)
            }

            Rectangle()
                .fill(AppTheme.border)
                .frame(height: 1)

            userSummary
        }
        .background(
            LinearGradient(
                colors: [
                    AppTheme.sidebar,
                    AppTheme.sidebar.opacity(0.94)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private var brandHeader: some View {
        HStack(spacing: 11) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(
                    LinearGradient(
                        colors: [AppTheme.amber, AppTheme.accent, AppTheme.red],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .shadow(color: AppTheme.accent.opacity(0.3), radius: 9, y: 4)

            VStack(alignment: .leading, spacing: 2) {
                Text("BrewLedger")
                    .font(.system(size: 16, weight: .bold))
                Text("Coffee operations")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.top, 18)
        .padding(.bottom, 15)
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

            VStack(alignment: .leading, spacing: 2) {
                Text(userDisplayName)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Text(roleDisplayName)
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
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 15)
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
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 18))
                .foregroundStyle(AppTheme.accent)
                .frame(width: 30, height: 30)
                .contentShape(Circle())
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

    private var roleDisplayName: String {
        switch session.normalizedRole {
        case "ADMIN":
            return "Administrator"
        case "KASIR":
            return "Kasir"
        case "GUDANG":
            return "Gudang"
        case "MANAGEMENT", "MANAJEMEN":
            return "Manajemen"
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
                Image(systemName: destination.systemImage)
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 21)

                Text(title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))

                Spacer()

                if isSelected {
                    Circle()
                        .fill(.white.opacity(0.9))
                        .frame(width: 5, height: 5)
                }
            }
            .foregroundStyle(isSelected ? .white : .primary.opacity(0.78))
            .padding(.horizontal, 12)
            .frame(height: 39)
            .background(
                Group {
                    if isSelected {
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.red],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    } else {
                        Color.primary.opacity(isHovering ? 0.065 : 0)
                    }
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .shadow(
                color: isSelected ? AppTheme.accent.opacity(0.22) : .clear,
                radius: 8,
                y: 4
            )
            .contentShape(RoundedRectangle(cornerRadius: 11))
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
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
