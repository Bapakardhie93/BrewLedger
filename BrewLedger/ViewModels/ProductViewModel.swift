//
//  ProductViewModel.swift
//  BrewLedger
//
//  Created by Bapakardhie Pacarnya Yaya on 02/06/26.
//

import Foundation
import Combine

@MainActor
final class ProductViewModel: ObservableObject {

    @Published
    var products: [ProductResponse] = []

    @Published
    var isLoading = false

    @Published
    var errorMessage: String?

    @Published var categories: [CategoryResponse] = []

    func loadProducts() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            products = try await ProductService().getProducts()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadCategories() async {
        do {
            categories = try await OperationsService.shared.categories()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func create(_ request: CreateProductRequest) async throws {
        _ = try await OperationsService.shared.createProduct(request)
        await loadProducts()
    }

    func update(id: Int, request: UpdateProductRequest) async throws {
        _ = try await OperationsService.shared.updateProduct(id: id, request: request)
        await loadProducts()
    }
}
