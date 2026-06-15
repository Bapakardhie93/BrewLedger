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
    case transactions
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

        case .transactions:
            return "Monitor Orderan"

        case .users:
            return "Kelola Users"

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

        case .transactions:
            return "cart"

        case .users:
            return "person.2"

        case .settings:
            return "gear"
        }
    }

    func isAvailable(for role: String) -> Bool {
        let normalizedRole = role.replacingOccurrences(of: "ROLE_", with: "")
        if normalizedRole == "ADMIN" { return true }

        switch self {
        case .products, .settings:
            return true
        case .dashboard, .purchaseOrders, .transactions:
            return normalizedRole == "MANAGEMENT"
        case .ingredients, .suppliers:
            return normalizedRole == "MANAGEMENT" || normalizedRole == "GUDANG"
        case .users:
            return false
        }
    }
}
