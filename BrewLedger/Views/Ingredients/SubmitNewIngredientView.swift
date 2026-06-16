import SwiftUI

struct SubmitNewIngredientView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: IngredientViewModel
    @State private var code = ""
    @State private var name = ""
    @State private var supplierID = 0
    @State private var unit = ""
    @State private var minimumStock = ""
    @State private var purchasePrice = ""
    @State private var packSize = ""
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var submitted = false

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(
                title: "Ajukan Bahan Baku Baru",
                subtitle: "Pengajuan akan ditinjau oleh tim Gudang"
            )
            Divider()
            Form {
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
                TextField("Kode bahan", text: $code)
                TextField("Nama bahan", text: $name)
                Picker("Supplier", selection: $supplierID) {
                    Text("Pilih supplier").tag(0)
                    ForEach(viewModel.suppliers) { supplier in
                        Text(supplier.name).tag(supplier.id)
                    }
                }
                TextField("Unit penggunaan, contoh ml/gram", text: $unit)
                TextField("Minimum stock", text: $minimumStock)
                TextField("Harga kemasan", text: $purchasePrice)
                TextField("Isi kemasan", text: $packSize)

                if let price = Double(purchasePrice), let size = Double(packSize), size > 0 {
                    LabeledContent("Harga per \(unit.isEmpty ? "unit" : unit)") {
                        Text((price / size).idr).bold()
                    }
                }
            }
            .formStyle(.grouped)
            .padding(10)
            Divider()
            SheetFormFooter(
                isSaving: isSaving,
                isValid: isValid,
                saveTitle: "Kirim Pengajuan",
                save: { Task { await submit() } }
            )
        }
        .frame(width: 560, height: 620)
        .onAppear { supplierID = viewModel.suppliers.first?.id ?? 0 }
        .alert("Pengajuan Berhasil", isPresented: $submitted) {
            Button("Selesai") { dismiss() }
        } message: {
            Text("Pengajuan bahan baku baru berhasil dikirim dan menunggu approval dari Gudang.")
        }
    }

    private var isValid: Bool {
        !code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && supplierID != 0
            && !unit.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (Double(minimumStock) ?? -1) >= 0
            && (Double(purchasePrice) ?? 0) > 0
            && (Double(packSize) ?? 0) > 0
    }

    private func submit() async {
        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await IngredientService.shared.submitNew(
                CreateIngredientRequest(
                    code: code,
                    name: name,
                    supplierId: supplierID,
                    unit: unit,
                    minimumStock: Double(minimumStock) ?? 0,
                    costPrice: 0,
                    purchasePrice: Double(purchasePrice) ?? 0,
                    packSize: Double(packSize) ?? 0
                )
            )
            submitted = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
