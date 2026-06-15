import SwiftUI

struct ContentView: View {
    @State private var selected: SidebarDestination = .dashboard
    @EnvironmentObject private var session: SessionManager
    @AppStorage("appearance_mode") private var appearanceMode = "system"

    private var destinations: [SidebarDestination] {
        SidebarDestination.allCases.filter { $0.isAvailable(for: session.role) }
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 220)

            Group {
                switch selected {
                case .dashboard:
                    DashboardView()
                case .products:
                    ProductsListView()
                case .ingredients:
                    IngredientsListView()
                case .suppliers:
                    SuppliersListView()
                case .purchaseOrders:
                    PurchaseOrdersListView()
                case .transactions:
                    TransactionsListView()
                case .users:
                    UserManagementView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 1000, minHeight: 700)
        .preferredColorScheme(preferredColorScheme)
        .onAppear { ensureValidSelection() }
        .onChange(of: session.role) {
            ensureValidSelection()
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 15, weight: .bold))
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.17))
                    .clipShape(RoundedRectangle(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 2) {
                    Text("BrewLedger")
                        .font(.headline)
                    Text(roleLabel)
                        .font(.caption2)
                        .opacity(0.8)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 20)

            Divider().overlay(.white.opacity(0.2))

            VStack(spacing: 7) {
                ForEach(destinations) { destination in
                    Button {
                        selected = destination
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: destination.systemImage)
                                .frame(width: 18)
                            Text(destination.title)
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                        }
                        .padding(.horizontal, 13)
                        .frame(height: 42)
                        .foregroundStyle(selected == destination ? DashboardSidebar.orange : .white)
                        .background(selected == destination ? Color.white : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)

            Spacer()

            Button {
                session.logout()
            } label: {
                Label("Keluar", systemImage: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 13, weight: .medium))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18)
                    .frame(height: 46)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white.opacity(0.9))
            .padding(.bottom, 12)
        }
        .foregroundStyle(.white)
        .background(
            LinearGradient(
                colors: [DashboardSidebar.orange, DashboardSidebar.red],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private var roleLabel: String {
        session.role
            .replacingOccurrences(of: "ROLE_", with: "")
            .lowercased()
    }

    private var preferredColorScheme: ColorScheme? {
        switch appearanceMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    private func ensureValidSelection() {
        if !selected.isAvailable(for: session.role),
           let firstDestination = destinations.first {
            selected = firstDestination
        }
    }
}

private enum DashboardSidebar {
    static let orange = Color(red: 1.0, green: 0.28, blue: 0.02)
    static let red = Color(red: 0.86, green: 0.01, blue: 0.02)
}

#Preview {
    ContentView()
        .environmentObject(SessionManager())
}
