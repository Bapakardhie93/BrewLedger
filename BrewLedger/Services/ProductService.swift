//
//  ProductService.swift
//  BrewLedger
//
//  Created by Bapakardhie Pacarnya Yaya on 02/06/26.
//

import Foundation

final class ProductService {
    static let shared = ProductService()

    func getProducts() async throws -> [ProductResponse] {
        try await NetworkClient.shared.request(
            endpoint: "/api/products"
        )
    }

    func create(_ request: CreateProductRequest) async throws -> ProductResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/products",
            method: "POST",
            body: try JSONEncoder().encode(request)
        )
    }

    func update(id: Int, request: UpdateProductRequest) async throws -> ProductResponse {
        try await NetworkClient.shared.request(
            endpoint: "/api/products/\(id)",
            method: "PUT",
            body: try JSONEncoder().encode(request)
        )
    }
}
