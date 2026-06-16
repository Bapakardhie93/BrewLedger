//
//  SidebarDestination.swift
//  BrewLedger
//
//  Created by Bapakardhie Pacarnya Yaya on 02/06/26.
//

import Foundation

enum SidebarDestination: String, CaseIterable, Identifiable {

    case dashboard
    case products
    case ingredients
    case suppliers
    case purchaseOrders
    case stockMovements
    case stockRequests
    case shiftManagement
    case transactions
    case tables
    case reports
    case activityLogs
    case users
    case settings

    var id: String {
        rawValue
    }

    var title: String {

        switch self {

        case .dashboard:
            return "Dashboard"

        case .products:
            return "Produk"

        case .ingredients:
            return "Bahan Baku"

        case .suppliers:
            return "Supplier"

        case .purchaseOrders:
            return "Persetujuan"

        case .stockMovements:
            return "Riwayat Stok"

        case .stockRequests:
            return "Pengajuan Update Stok"

        case .shiftManagement:
            return "Manajemen Shift"

        case .transactions:
            return "Monitor Orderan"

        case .tables:
            return "Manajemen Meja"

        case .reports:
            return "Laporan"

        case .activityLogs:
            return "Log Audit"

        case .users:
            return "Manajemen User"

        case .settings:
            return "Pengaturan"
        }
    }

    var systemImage: String {

        switch self {

        case .dashboard:
            return "square.grid.2x2"

        case .products:
            return "cup.and.saucer"

        case .ingredients:
            return "shippingbox"

        case .suppliers:
            return "person.3"

        case .purchaseOrders:
            return "bell"

        case .stockMovements:
            return "arrow.left.arrow.right.circle"

        case .stockRequests:
            return "shippingbox.and.arrow.backward"

        case .shiftManagement:
            return "person.badge.clock"

        case .transactions:
            return "cart"

        case .tables:
            return "table.furniture"

        case .reports:
            return "chart.bar"

        case .activityLogs:
            return "clock.arrow.circlepath"

        case .users:
            return "person.2"

        case .settings:
            return "gear"
        }
    }

    func isAvailable(for role: String) -> Bool {
        let normalizedRole = role.replacingOccurrences(of: "ROLE_", with: "").uppercased()
        if normalizedRole == "ADMIN" { return self != .users }
        if normalizedRole == "GUDANG" {
            return [
                .dashboard,
                .ingredients,
                .stockMovements,
                .stockRequests,
                .purchaseOrders
            ].contains(self)
        }

        switch self {
        case .products, .tables, .settings:
            return true
        case .dashboard, .transactions, .reports, .activityLogs, .shiftManagement:
            return normalizedRole == "MANAGEMENT"
        case .purchaseOrders:
            return normalizedRole == "MANAGEMENT" || normalizedRole == "GUDANG"
        case .stockMovements, .stockRequests:
            return normalizedRole == "MANAGEMENT"
        case .ingredients, .suppliers:
            return normalizedRole == "MANAGEMENT" || normalizedRole == "GUDANG"
        case .users:
            return normalizedRole == "MANAGEMENT"
        }
    }

    func title(for role: String) -> String {
        let normalizedRole = role.replacingOccurrences(of: "ROLE_", with: "").uppercased()
        return self == .dashboard && normalizedRole == "GUDANG"
            ? "Dashboard Gudang"
            : title
    }
}
