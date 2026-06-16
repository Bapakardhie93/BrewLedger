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
    @Published var ingredients: [IngredientResponse] = []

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
            async let categoryRequest = OperationsService.shared.categories()
            async let ingredientRequest = OperationsService.shared.ingredients()
            categories = try await categoryRequest
            ingredients = try await ingredientRequest
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func create(_ request: CreateProductRequest) async throws {
        _ = try await ProductService.shared.create(request)
        await loadProducts()
    }

    func update(id: Int, request: UpdateProductRequest) async throws {
        _ = try await ProductService.shared.update(id: id, request: request)
        await loadProducts()
    }
}

typealias ProductFormViewModel = ProductViewModel
