import SwiftUI

struct ProductRecipeDraft: Identifiable {
    let id = UUID()
    var ingredientID = 0
    var quantity = ""
}

struct ProductPricingSection: View {
    @Binding var sellingPrice: String
    @Binding var useCustomHpp: Bool
    @Binding var customHpp: String
    @Binding var margin: String

    var body: some View {
        Section("HPP dan Harga Jual") {
            TextField("Harga jual", text: $sellingPrice)
            Toggle("Gunakan custom HPP", isOn: $useCustomHpp)
            TextField("Custom HPP", text: $customHpp)
                .disabled(!useCustomHpp)
            TextField("Margin keuntungan (%)", text: $margin)
        }
    }
}

struct ProductRecipeSection: View {
    @Binding var items: [ProductRecipeDraft]
    let ingredients: [IngredientResponse]

    var body: some View {
        Section("Resep Bahan Baku") {
            ForEach($items) { $item in
                HStack {
                    Picker("Bahan", selection: $item.ingredientID) {
                        Text("Pilih bahan").tag(0)
                        ForEach(ingredients) { ingredient in
                            Text("\(ingredient.name) (\(ingredient.unit))").tag(ingredient.id)
                        }
                    }
                    TextField("Jumlah", text: $item.quantity)
                        .frame(width: 110)
                    Button(role: .destructive) {
                        items.removeAll { $0.id == item.id }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                }
            }

            Button {
                items.append(ProductRecipeDraft())
            } label: {
                Label("Tambah Bahan", systemImage: "plus")
            }
        }
    }
}

struct ProductPricingSummary: View {
    let product: ProductResponse

    var body: some View {
        if product.hpp != nil || product.calculatedHpp != nil || product.recommendedSellingPrice != nil {
            VStack(alignment: .leading, spacing: 5) {
                Divider()
                pricingRow("HPP Otomatis", product.calculatedHpp?.idr ?? "-")
                pricingRow(
                    product.useCustomHpp == true ? "HPP Aktif (Custom)" : "HPP Aktif (Otomatis)",
                    product.hpp?.idr ?? "-"
                )
                pricingRow("Margin", product.margin.map { "\($0.tidyNumber)%" } ?? "-")
                pricingRow("Harga Rekomendasi", product.recommendedSellingPrice?.idr ?? "-")
                pricingRow("Harga Jual Saat Ini", product.sellingPrice.idr, emphasized: true)

                if let recipeItems = product.recipeItems, !recipeItems.isEmpty {
                    Text("Resep: " + recipeItems.map {
                        "\($0.ingredientName ?? "Bahan #\($0.ingredientId ?? 0)") \($0.quantityRequired.tidyNumber) \($0.unit ?? "")"
                    }.joined(separator: ", "))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                }
            }
        }
    }

    private func pricingRow(_ title: String, _ value: String, emphasized: Bool = false) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(emphasized ? .bold : .regular)
        }
        .font(.caption)
    }
}
