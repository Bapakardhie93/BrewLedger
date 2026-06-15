import SwiftUI
import Charts

private enum DashboardTheme {
    static let orange = Color(red: 1.0, green: 0.30, blue: 0.03)
    static let red = Color(red: 0.94, green: 0.05, blue: 0.03)
    static let background = Color(nsColor: .windowBackgroundColor)
    static let card = Color(nsColor: .controlBackgroundColor)
    static let border = Color.primary.opacity(0.08)
}

struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @AppStorage("compact_dashboard") private var compactDashboard = false

    var body: some View {
        ZStack {
            DashboardTheme.background.ignoresSafeArea()

            if viewModel.isLoading && viewModel.dashboard == nil {
                ProgressView("Memuat dashboard...")
                    .controlSize(.large)
            } else if let dashboard = viewModel.dashboard {
                dashboardContent(dashboard)
            } else {
                ContentUnavailableView {
                    Label("Dashboard Tidak Tersedia", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(viewModel.errorMessage ?? "Data dashboard gagal dimuat.")
                } actions: {
                    Button("Coba Lagi") {
                        Task { await viewModel.loadDashboard() }
                    }
                }
            }
        }
        .task {
            await viewModel.loadDashboard()
        }
    }

    private func dashboardContent(_ dashboard: DashboardStats) -> some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: compactDashboard ? 12 : 20) {
                    DashboardHeader(
                        generatedAt: dashboard.generatedAt,
                        isRefreshing: viewModel.isLoading
                    ) {
                        Task { await viewModel.loadDashboard() }
                    }

                    LazyVGrid(
                        columns: [
                            GridItem(.adaptive(minimum: 205, maximum: 360), spacing: 16)
                        ],
                        spacing: 16
                    ) {
                        MetricCard(
                            title: "Penjualan Hari Ini",
                            value: dashboard.todaySales.rupiah,
                            icon: "dollarsign",
                            tint: .orange,
                            change: dashboard.salesChangePercentage
                        )
                        MetricCard(
                            title: "Transaksi Hari Ini",
                            value: "\(dashboard.todayTransactions)",
                            icon: "receipt",
                            tint: .blue,
                            change: dashboard.transactionChangePercentage
                        )
                        MetricCard(
                            title: "Stok Kritis",
                            value: "\(dashboard.criticalStockCount) bahan",
                            icon: "shippingbox.fill",
                            tint: .green
                        )
                        MetricCard(
                            title: "Pending Approval",
                            value: "\(dashboard.pendingApprovalCount)",
                            icon: "bell",
                            tint: .yellow
                        )
                    }

                    LazyVGrid(
                        columns: [
                            GridItem(.adaptive(minimum: 260, maximum: 520), spacing: 16)
                        ],
                        spacing: 16
                    ) {
                        RevenueCard(totalSales: dashboard.totalSales)
                        SummaryCard(
                            title: "Total Transaksi",
                            value: "\(dashboard.totalTransactions)",
                            caption: "Semua waktu",
                            icon: "cart",
                            tint: .blue
                        )
                        SummaryCard(
                            title: "Total Pengguna",
                            value: "\(dashboard.activeUsers)",
                            caption: "Aktif di sistem",
                            icon: "person.2",
                            tint: .purple
                        )
                    }

                    if proxy.size.width >= 900 {
                        HStack(alignment: .top, spacing: 16) {
                            SalesTrendCard(days: dashboard.lastSevenDays)
                                .frame(maxWidth: .infinity)
                            CategoryChartCard(categories: dashboard.salesByCategory)
                                .frame(width: max(300, proxy.size.width * 0.32))
                        }
                    } else {
                        SalesTrendCard(days: dashboard.lastSevenDays)
                        CategoryChartCard(categories: dashboard.salesByCategory)
                    }

                    TransactionVolumeCard(days: dashboard.lastSevenDays)

                    if proxy.size.width >= 820 {
                        HStack(alignment: .top, spacing: 16) {
                            BestProductsCard(products: dashboard.topSellingProducts)
                            CriticalStocksCard(stocks: dashboard.criticalStocks)
                        }
                    } else {
                        BestProductsCard(products: dashboard.topSellingProducts)
                        CriticalStocksCard(stocks: dashboard.criticalStocks)
                    }

                    RecentTransactionsCard(transactions: dashboard.recentTransactions)
                }
                .padding(compactDashboard ? 18 : 28)
                .frame(maxWidth: 1380)
                .frame(maxWidth: .infinity)
            }
            .refreshable {
                await viewModel.loadDashboard()
            }
        }
    }
}

private struct DashboardHeader: View {
    let generatedAt: String
    let isRefreshing: Bool
    let refresh: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Dashboard Overview")
                    .font(.system(size: 25, weight: .bold))
                Text("Diperbarui \(generatedAt.dashboardDate)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: refresh) {
                Label(isRefreshing ? "Memuat" : "Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .disabled(isRefreshing)
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color
    var change: Double?

    var body: some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 34, height: 34)
                    .background(tint.opacity(0.14))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(value)
                    .font(.system(size: 20, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if let change {
                    Label(
                        "\(abs(change), specifier: "%.1f")% dari kemarin",
                        systemImage: change >= 0 ? "arrow.up" : "arrow.down"
                    )
                    .font(.caption2)
                    .foregroundStyle(change >= 0 ? .green : .red)
                } else {
                    Text("Perlu perhatian")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 142)
    }
}

private struct RevenueCard: View {
    let totalSales: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "waveform.path.ecg")
                .font(.title3)
            Text("Total Pendapatan")
                .font(.caption)
            Text(totalSales.rupiah)
                .font(.system(size: 23, weight: .bold))
            Text("Semua waktu")
                .font(.caption2)
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .leading)
        .background(
            LinearGradient(
                colors: [DashboardTheme.orange, DashboardTheme.red],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: DashboardTheme.red.opacity(0.16), radius: 14, y: 8)
    }
}

private struct SummaryCard: View {
    let title: String
    let value: String
    let caption: String
    let icon: String
    let tint: Color

    var body: some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 23, weight: .bold))
                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(minHeight: 132)
    }
}

private struct SalesTrendCard: View {
    let days: [DailySales]

    var body: some View {
        DashboardCard(title: "Tren Penjualan", subtitle: "7 hari terakhir") {
            Chart(days) { day in
                AreaMark(
                    x: .value("Hari", day.dayLabel),
                    y: .value("Penjualan", day.sales)
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [DashboardTheme.orange.opacity(0.24), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Hari", day.dayLabel),
                    y: .value("Penjualan", day.sales)
                )
                .foregroundStyle(DashboardTheme.orange)
                .lineStyle(StrokeStyle(lineWidth: 2.5))
                .interpolationMethod(.catmullRom)
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisGridLine(stroke: StrokeStyle(dash: [3]))
                        .foregroundStyle(.secondary.opacity(0.18))
                    AxisValueLabel {
                        if let amount = value.as(Double.self) {
                            Text(amount.compactCurrency)
                        }
                    }
                }
            }
            .frame(height: 235)
        }
    }
}

private struct CategoryChartCard: View {
    let categories: [CategorySales]

    private let colors: [Color] = [
        DashboardTheme.orange, .red, .yellow, .pink, .purple, .blue
    ]

    var body: some View {
        DashboardCard(title: "Kategori", subtitle: "Berdasarkan penjualan") {
            if categories.isEmpty {
                DashboardEmptyState(text: "Belum ada data kategori")
                    .frame(height: 235)
            } else {
                Chart(Array(categories.enumerated()), id: \.element.id) { index, category in
                    SectorMark(
                        angle: .value("Persentase", category.percentage),
                        innerRadius: .ratio(0.54),
                        angularInset: 1.5
                    )
                    .foregroundStyle(colors[index % colors.count])
                }
                .frame(height: 170)

                HStack(spacing: 12) {
                    ForEach(Array(categories.prefix(3).enumerated()), id: \.element.id) { index, category in
                        HStack(spacing: 5) {
                            Circle()
                                .fill(colors[index % colors.count])
                                .frame(width: 7, height: 7)
                            Text("\(category.categoryName) \(category.percentage, specifier: "%.0f")%")
                                .font(.caption2)
                        }
                    }
                }
                .lineLimit(1)
            }
        }
    }
}

private struct TransactionVolumeCard: View {
    let days: [DailySales]

    var body: some View {
        DashboardCard(title: "Volume Transaksi Harian", subtitle: "Jumlah order per hari") {
            Chart(days) { day in
                BarMark(
                    x: .value("Hari", day.dayLabel),
                    y: .value("Transaksi", day.transactionCount)
                )
                .foregroundStyle(DashboardTheme.orange.opacity(0.82))
                .cornerRadius(5)
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisGridLine(stroke: StrokeStyle(dash: [3]))
                        .foregroundStyle(.secondary.opacity(0.18))
                    AxisValueLabel()
                }
            }
            .frame(height: 180)
        }
    }
}

private struct BestProductsCard: View {
    let products: [TopSellingProduct]

    var body: some View {
        DashboardCard(title: "Produk Terlaris", subtitle: "Berdasarkan jumlah terjual") {
            if products.isEmpty {
                DashboardEmptyState(text: "Belum ada produk terjual")
            } else {
                VStack(spacing: 14) {
                    ForEach(Array(products.enumerated()), id: \.element.id) { index, product in
                        HStack(spacing: 12) {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .foregroundStyle(index == 0 ? .white : DashboardTheme.orange)
                                .frame(width: 25, height: 25)
                                .background(index == 0 ? DashboardTheme.orange : DashboardTheme.orange.opacity(0.13))
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(product.productName)
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    Text("\(product.quantitySold) terjual")
                                        .font(.caption)
                                }
                                ProgressView(
                                    value: Double(product.quantitySold),
                                    total: Double(max(products.first?.quantitySold ?? 1, 1))
                                )
                                .tint(DashboardTheme.orange)
                            }

                            Text(product.revenue.rupiah)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 95, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct CriticalStocksCard: View {
    let stocks: [CriticalStock]

    var body: some View {
        DashboardCard(title: "Peringatan Stok", subtitle: "Bahan baku perlu diisi ulang") {
            if stocks.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 30))
                        .foregroundStyle(.green)
                    Text("Semua stok dalam batas aman")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                .frame(maxWidth: .infinity, minHeight: 100)
            } else {
                VStack(spacing: 12) {
                    ForEach(stocks.prefix(5)) { stock in
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(stock.name)
                                    .font(.subheadline.weight(.medium))
                                Text("\(stock.currentStock.cleanNumber) \(stock.unit) tersisa")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("-\(stock.shortage.cleanNumber) \(stock.unit)")
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct RecentTransactionsCard: View {
    let transactions: [RecentTransaction]

    var body: some View {
        DashboardCard(title: "Transaksi Terbaru", subtitle: "\(transactions.count) transaksi terakhir") {
            if transactions.isEmpty {
                DashboardEmptyState(text: "Belum ada transaksi")
            } else {
                VStack(spacing: 0) {
                    TransactionHeader()
                    Divider()

                    ForEach(transactions) { transaction in
                        HStack(spacing: 12) {
                            Text(transaction.invoiceNumber)
                                .font(.caption.monospaced())
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(transaction.cashierName)
                                .font(.caption)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(transaction.transactionDate.dashboardTime)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(transaction.total.rupiah)
                                .font(.caption.weight(.semibold))
                                .frame(maxWidth: .infinity, alignment: .trailing)
                            Text(transaction.status)
                                .font(.caption2.bold())
                                .foregroundStyle(transaction.status == "PAID" ? .green : .orange)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(
                                    (transaction.status == "PAID" ? Color.green : Color.orange)
                                        .opacity(0.12)
                                )
                                .clipShape(Capsule())
                                .frame(width: 80)
                        }
                        .padding(.vertical, 11)
                        Divider()
                    }
                }
            }
        }
    }
}

private struct TransactionHeader: View {
    var body: some View {
        HStack(spacing: 12) {
            Text("No. Transaksi").frame(maxWidth: .infinity, alignment: .leading)
            Text("Kasir").frame(maxWidth: .infinity, alignment: .leading)
            Text("Waktu").frame(maxWidth: .infinity, alignment: .leading)
            Text("Total").frame(maxWidth: .infinity, alignment: .trailing)
            Text("Status").frame(width: 80)
        }
        .font(.caption2.bold())
        .foregroundStyle(.secondary)
        .padding(.vertical, 8)
    }
}

private struct DashboardCard<Content: View>: View {
    var title: String?
    var subtitle: String?
    @ViewBuilder let content: Content

    init(
        title: String? = nil,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.headline)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(DashboardTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(DashboardTheme.border, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.035), radius: 10, y: 4)
    }
}

private struct DashboardEmptyState: View {
    let text: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.bar.xaxis")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 90)
    }
}

private extension Double {
    var rupiah: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "IDR"
        formatter.currencySymbol = "Rp "
        formatter.maximumFractionDigits = 0
        formatter.locale = Locale(identifier: "id_ID")
        return formatter.string(from: NSNumber(value: self)) ?? "Rp 0"
    }

    var compactCurrency: String {
        switch abs(self) {
        case 1_000_000...:
            return "\(String(format: "%.1f", self / 1_000_000)) jt"
        case 1_000...:
            return "\(String(format: "%.0f", self / 1_000)) rb"
        default:
            return "\(Int(self))"
        }
    }

    var cleanNumber: String {
        truncatingRemainder(dividingBy: 1) == 0
            ? String(format: "%.0f", self)
            : String(format: "%.1f", self)
    }
}

private extension String {
    var dashboardDate: String {
        parsedAPIDate?.formatted(date: .abbreviated, time: .shortened) ?? self
    }

    var dashboardTime: String {
        parsedAPIDate?.formatted(date: .omitted, time: .shortened) ?? self
    }

    var parsedAPIDate: Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: self) {
            return date
        }
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: self) {
            return date
        }

        let localFormatter = DateFormatter()
        localFormatter.locale = Locale(identifier: "en_US_POSIX")
        localFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return localFormatter.date(from: self)
    }
}
