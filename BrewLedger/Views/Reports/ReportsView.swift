import SwiftUI
import Charts
import AppKit
import UniformTypeIdentifiers

struct ReportsView: View {
    @StateObject private var viewModel = ReportsViewModel()
    @State private var activeTab = 0
    @State private var isExporting = false
    @State private var exportError: String?

    var body: some View {
        ModernPage(
            title: "Laporan",
            subtitle: "Analisis penjualan, pembelian, dan status inventori bahan baku"
        ) {
            HStack(spacing: 12) {
                if activeTab == 0 || activeTab == 1 {
                    DatePicker("Mulai", selection: $viewModel.startDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()

                    DatePicker("Selesai", selection: $viewModel.endDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()

                    Button {
                        Task {
                            if activeTab == 0 {
                                await viewModel.loadSalesReport()
                            } else {
                                await viewModel.loadPurchasesReport()
                            }
                        }
                    } label: {
                        Label("Muat Laporan", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button {
                        Task {
                            await viewModel.loadInventoryReport()
                        }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.bordered)
                }

                Button {
                    exportCSV()
                } label: {
                    if isExporting {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Ekspor CSV", systemImage: "doc.text.fill")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.orange)
                .disabled(isExporting)
            }
        } content: {
            VStack(alignment: .leading, spacing: 20) {
                if let error = exportError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Picker("", selection: $activeTab) {
                    Text("Laporan Penjualan").tag(0)
                    Text("Laporan Pembelian").tag(1)
                    Text("Laporan Inventori").tag(2)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 450)

                if viewModel.isLoading {
                    LoadingCard(text: "Memuat laporan...")
                } else if let error = viewModel.errorMessage {
                    ErrorCard(message: error) {
                        Task {
                            await reloadActiveTab()
                        }
                    }
                } else {
                    switch activeTab {
                    case 0:
                        salesReportView
                    case 1:
                        purchasesReportView
                    default:
                        inventoryReportView
                    }
                }
            }
        }
        .task {
            await reloadActiveTab()
        }
        .onChange(of: activeTab) {
            Task {
                await reloadActiveTab()
            }
        }
    }

    private func reloadActiveTab() async {
        exportError = nil
        if activeTab == 0 {
            await viewModel.loadSalesReport()
        } else if activeTab == 1 {
            await viewModel.loadPurchasesReport()
        } else {
            await viewModel.loadInventoryReport()
        }
    }

    private func exportCSV() {
        isExporting = true
        exportError = nil
        Task {
            do {
                let csvContent: String
                let fileName: String
                if activeTab == 0 {
                    csvContent = try await viewModel.downloadSalesReportCSV()
                    fileName = "Laporan_Penjualan_\(viewModel.startDateString)_ke_\(viewModel.endDateString).csv"
                } else if activeTab == 1 {
                    csvContent = try await viewModel.downloadPurchasesReportCSV()
                    fileName = "Laporan_Pembelian_\(viewModel.startDateString)_ke_\(viewModel.endDateString).csv"
                } else {
                    csvContent = try await viewModel.downloadInventoryReportCSV()
                    fileName = "Laporan_Inventori.csv"
                }
                saveCSV(content: csvContent, defaultName: fileName)
            } catch {
                exportError = "Gagal mengekspor CSV: \(error.localizedDescription)"
            }
            isExporting = false
        }
    }

    private func saveCSV(content: String, defaultName: String) {
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.commaSeparatedText]
        savePanel.nameFieldStringValue = defaultName
        savePanel.title = "Simpan Laporan CSV"
        savePanel.begin { response in
            if response == .OK, let url = savePanel.url {
                do {
                    try content.write(to: url, atomically: true, encoding: .utf8)
                } catch {
                    self.exportError = "Gagal menulis berkas: \(error.localizedDescription)"
                }
            }
        }
    }

    // MARK: - Sales Report View
    @ViewBuilder
    private var salesReportView: some View {
        if let report = viewModel.salesReport {
            VStack(alignment: .leading, spacing: 20) {
                // Metric cards
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 180), spacing: 14)], spacing: 14) {
                    StatTile(title: "Total Penjualan", value: report.totalSalesAmount.idr, icon: "dollarsign.circle.fill", tint: .orange)
                    StatTile(title: "Total Transaksi", value: "\(report.totalTransactions)", icon: "receipt", tint: .blue)
                    StatTile(title: "Rata-rata Order", value: report.averageTransactionValue.idr, icon: "chart.line.uptrend.xyaxis", tint: .purple)
                    StatTile(title: "Pajak Terkumpul", value: report.taxAmount.idr, icon: "percent", tint: .green)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 240), spacing: 14)], spacing: 14) {
                    StatTile(title: "Total COGS (HPP)", value: report.totalCogs.idr, icon: "bag.fill", tint: .red)
                    StatTile(title: "Laba Kotor", value: report.grossProfit.idr, icon: "arrow.up.right.circle.fill", tint: .green)
                    StatTile(title: "Margin Laba", value: String(format: "%.2f%%", report.grossProfitMargin), icon: "chart.pie.fill", tint: .teal)
                }

                // Sales Trend Chart
                ModernCard(title: "Tren Penjualan Harian", subtitle: "Total penjualan bersih per hari") {
                    if report.dailySales.isEmpty {
                        Text("Belum ada data penjualan pada periode ini.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 200, alignment: .center)
                    } else {
                        Chart(report.dailySales) { item in
                            AreaMark(
                                x: .value("Tanggal", item.date.apiDisplayDateOnly),
                                y: .value("Penjualan", item.totalSales)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [AppTheme.orange.opacity(0.24), .clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Tanggal", item.date.apiDisplayDateOnly),
                                y: .value("Penjualan", item.totalSales)
                            )
                            .foregroundStyle(AppTheme.orange)
                            .lineStyle(StrokeStyle(lineWidth: 2.5))
                            .interpolationMethod(.catmullRom)
                        }
                        .chartYAxis {
                            AxisMarks { value in
                                AxisGridLine(stroke: StrokeStyle(dash: [3]))
                                    .foregroundStyle(.secondary.opacity(0.18))
                                AxisValueLabel {
                                    if let amount = value.as(Double.self) {
                                        Text(amount.compactCurrencyFormat)
                                    }
                                }
                            }
                        }
                        .frame(height: 250)
                    }
                }

                // Table detail products sold
                ModernCard(title: "Penjualan per Produk", subtitle: "Daftar kontribusi penjualan tiap menu") {
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Text("Nama Produk").font(.caption.bold()).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                            Text("Terjual").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 80, alignment: .trailing)
                            Text("Pendapatan").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 120, alignment: .trailing)
                            Text("COGS (HPP)").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 120, alignment: .trailing)
                            Text("Laba Kotor").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 120, alignment: .trailing)
                        }
                        .padding(.vertical, 8)
                        Divider()

                        if report.salesByProduct.isEmpty {
                            Text("Tidak ada produk terjual.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 20)
                                .frame(maxWidth: .infinity, alignment: .center)
                        } else {
                            ForEach(report.salesByProduct) { item in
                                HStack(spacing: 12) {
                                    Text(item.productName).font(.subheadline.weight(.medium)).frame(maxWidth: .infinity, alignment: .leading)
                                    Text("\(item.quantitySold)").font(.subheadline).frame(width: 80, alignment: .trailing)
                                    Text(item.totalRevenue.idr).font(.subheadline).frame(width: 120, alignment: .trailing)
                                    Text(item.totalCogs.idr).font(.subheadline).foregroundStyle(.secondary).frame(width: 120, alignment: .trailing)
                                    Text(item.grossProfit.idr).font(.subheadline.bold()).foregroundStyle(.green).frame(width: 120, alignment: .trailing)
                                }
                                .padding(.vertical, 10)
                                Divider()
                            }
                        }
                    }
                }
            }
        } else {
            EmptyCard(title: "Laporan belum dimuat", message: "Tekan Muat Laporan untuk mengambil data.", icon: "chart.bar.fill")
        }
    }

    // MARK: - Purchases Report View
    @ViewBuilder
    private var purchasesReportView: some View {
        if let report = viewModel.purchasesReport {
            VStack(alignment: .leading, spacing: 20) {
                // Metric cards
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 14)], spacing: 14) {
                    StatTile(title: "Total Pembelian", value: report.totalPurchaseAmount.idr, icon: "cart.fill", tint: .blue)
                    StatTile(title: "Total Order PO", value: "\(report.totalOrders) order", icon: "doc.text.fill", tint: .orange)
                    StatTile(title: "PO Diterima (Received)", value: "\(report.receivedOrders)", icon: "checkmark.circle.fill", tint: .green)
                    StatTile(title: "PO Draft", value: "\(report.draftOrders)", icon: "pencil.circle.fill", tint: .gray)
                }

                // Daily Purchases Chart
                ModernCard(title: "Pembelian Harian", subtitle: "Tren pengeluaran pembelian bahan baku") {
                    if report.dailyPurchases.isEmpty {
                        Text("Belum ada data pembelian pada periode ini.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, minHeight: 200, alignment: .center)
                    } else {
                        Chart(report.dailyPurchases) { item in
                            BarMark(
                                x: .value("Tanggal", item.date.apiDisplayDateOnly),
                                y: .value("Pengeluaran", item.totalSpent)
                            )
                            .foregroundStyle(Color.blue.opacity(0.8))
                            .cornerRadius(4)
                        }
                        .chartYAxis {
                            AxisMarks { value in
                                AxisGridLine(stroke: StrokeStyle(dash: [3]))
                                    .foregroundStyle(.secondary.opacity(0.18))
                                AxisValueLabel {
                                    if let amount = value.as(Double.self) {
                                        Text(amount.compactCurrencyFormat)
                                    }
                                }
                            }
                        }
                        .frame(height: 230)
                    }
                }

                // Table supplier details
                ModernCard(title: "Pembelian per Supplier", subtitle: "Daftar pengeluaran restok per rekanan supplier") {
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Text("Nama Supplier").font(.caption.bold()).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                            Text("Jumlah Order PO").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 150, alignment: .trailing)
                            Text("Total Pembelian").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 180, alignment: .trailing)
                        }
                        .padding(.vertical, 8)
                        Divider()

                        if report.purchaseBySupplier.isEmpty {
                            Text("Tidak ada pembelian ke supplier.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 20)
                                .frame(maxWidth: .infinity, alignment: .center)
                        } else {
                            ForEach(report.purchaseBySupplier) { item in
                                HStack(spacing: 12) {
                                    Text(item.supplierName).font(.subheadline.weight(.medium)).frame(maxWidth: .infinity, alignment: .leading)
                                    Text("\(item.orderCount) order").font(.subheadline).frame(width: 150, alignment: .trailing)
                                    Text(item.totalSpent.idr).font(.subheadline.bold()).foregroundStyle(.blue).frame(width: 180, alignment: .trailing)
                                }
                                .padding(.vertical, 10)
                                Divider()
                            }
                        }
                    }
                }
            }
        } else {
            EmptyCard(title: "Laporan belum dimuat", message: "Tekan Muat Laporan untuk mengambil data.", icon: "cart.fill")
        }
    }

    // MARK: - Inventory Report View
    @ViewBuilder
    private var inventoryReportView: some View {
        if let report = viewModel.inventoryReport {
            VStack(alignment: .leading, spacing: 20) {
                // Metric cards
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 14)], spacing: 14) {
                    StatTile(title: "Total Jenis Bahan Baku", value: "\(report.totalIngredients) jenis", icon: "shippingbox.fill", tint: .teal)
                    StatTile(title: "Bahan Baku Stok Rendah", value: "\(report.lowStockIngredientsCount) bahan", icon: "exclamationmark.triangle.fill", tint: .red)
                    StatTile(title: "Total Nilai Inventori", value: report.totalInventoryValue.idr, icon: "banknote.fill", tint: .green)
                }

                // Table Inventory Details
                ModernCard(title: "Status Stok Bahan Baku", subtitle: "Status persediaan bahan baku real-time") {
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Text("Kode").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 90, alignment: .leading)
                            Text("Nama Bahan Baku").font(.caption.bold()).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                            Text("Stok Sekarang").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 120, alignment: .trailing)
                            Text("Min. Stok").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 100, alignment: .trailing)
                            Text("Harga Pokok (HPP)").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 120, alignment: .trailing)
                            Text("Total Nilai").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 120, alignment: .trailing)
                            Text("Status").font(.caption.bold()).foregroundStyle(.secondary).frame(width: 100, alignment: .center)
                        }
                        .padding(.vertical, 8)
                        Divider()

                        if report.ingredientStockStatus.isEmpty {
                            Text("Tidak ada data bahan baku.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 20)
                                .frame(maxWidth: .infinity, alignment: .center)
                        } else {
                            ForEach(report.ingredientStockStatus) { item in
                                HStack(spacing: 12) {
                                    Text(item.ingredientCode).font(.caption.monospaced()).frame(width: 90, alignment: .leading)
                                    Text(item.ingredientName).font(.subheadline.weight(.medium)).frame(maxWidth: .infinity, alignment: .leading)
                                    Text(item.currentStock.tidyNumber).font(.subheadline).frame(width: 120, alignment: .trailing)
                                    Text(item.minimumStock.tidyNumber).font(.subheadline).foregroundStyle(.secondary).frame(width: 100, alignment: .trailing)
                                    Text(item.costPrice.idr).font(.subheadline).foregroundStyle(.secondary).frame(width: 120, alignment: .trailing)
                                    Text(item.totalValue.idr).font(.subheadline.bold()).frame(width: 120, alignment: .trailing)
                                    StatusPill(
                                        text: item.isLowStock ? "Stok Rendah" : "Aman",
                                        color: item.isLowStock ? .red : .green
                                    )
                                    .frame(width: 100)
                                }
                                .padding(.vertical, 10)
                                Divider()
                            }
                        }
                    }
                }
            }
        } else {
            EmptyCard(title: "Laporan belum dimuat", message: "Tekan Refresh untuk mengambil data.", icon: "shippingbox.fill")
        }
    }
}

// MARK: - Helper Formatting Extensions
private extension String {
    var apiDisplayDateOnly: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        if let date = formatter.date(from: self) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateFormat = "d MMM"
            displayFormatter.locale = Locale(identifier: "id_ID")
            return displayFormatter.string(from: date)
        }
        return self
    }
}

private extension Double {
    var compactCurrencyFormat: String {
        switch abs(self) {
        case 1_000_000...:
            return "\(String(format: "%.1f", self / 1_000_000)) jt"
        case 1_000...:
            return "\(String(format: "%.0f", self / 1_000)) rb"
        default:
            return "\(Int(self))"
        }
    }
}
