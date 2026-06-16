import SwiftUI
import Charts

private enum DashboardTheme {
    static let orange = AppTheme.accent
    static let red = AppTheme.red
    static let amber = AppTheme.amber
    static let green = AppTheme.green
    static let blue = AppTheme.blue
    static let background = AppTheme.background
    static let card = AppTheme.card
    static let border = AppTheme.border
}

struct DashboardView: View {
    @ObservedObject private var viewModel: DashboardViewModel
    @AppStorage("compact_dashboard") private var compactDashboard = false

    init(viewModel: DashboardViewModel) {
        self.viewModel = viewModel
    }

    var body: some View {
        ZStack {
            DashboardTheme.background.ignoresSafeArea()
            LinearGradient(
                colors: [
                    DashboardTheme.orange.opacity(0.045),
                    .clear,
                    DashboardTheme.blue.opacity(0.025)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if viewModel.isLoading && viewModel.dashboard == nil {
                DashboardLoadingView()
            } else if let dashboard = viewModel.dashboard {
                dashboardContent(dashboard)
            } else {
                ContentUnavailableView {
                    Label("Dashboard Tidak Tersedia", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(viewModel.errorMessage ?? "Data dashboard gagal dimuat.")
                } actions: {
                    Button("Coba Lagi") {
                        Task { await viewModel.loadDashboard(forceRefresh: true) }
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
                        Task { await viewModel.loadDashboard(forceRefresh: true) }
                    }

                    BusinessPulseCard(dashboard: dashboard)

                    LazyVGrid(
                        columns: metricColumns(for: proxy.size.width),
                        spacing: 16
                    ) {
                        MetricCard(
                            title: "Penjualan Hari Ini",
                            value: dashboard.todaySales.rupiah,
                            icon: "chart.line.uptrend.xyaxis",
                            tint: DashboardTheme.orange,
                            change: dashboard.salesChangePercentage,
                            caption: "dibanding kemarin"
                        )
                        MetricCard(
                            title: "Transaksi Hari Ini",
                            value: "\(dashboard.todayTransactions)",
                            icon: "receipt.fill",
                            tint: DashboardTheme.blue,
                            change: dashboard.transactionChangePercentage,
                            caption: "order selesai"
                        )
                        MetricCard(
                            title: "Stok Kritis",
                            value: "\(dashboard.criticalStockCount) bahan",
                            icon: "shippingbox.fill",
                            tint: DashboardTheme.green,
                            caption: "perlu restock"
                        )
                        MetricCard(
                            title: "Pending Approval",
                            value: "\(dashboard.pendingApprovalCount)",
                            icon: "bell.badge.fill",
                            tint: DashboardTheme.amber,
                            caption: "menunggu tindakan"
                        )
                    }

                    LazyVGrid(
                        columns: summaryColumns(for: proxy.size.width),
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
                                .frame(maxWidth: .infinity, minHeight: 348)
                            CategoryChartCard(categories: dashboard.salesByCategory)
                                .frame(width: max(320, proxy.size.width * 0.33))
                                .frame(minHeight: 348)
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
                await viewModel.loadDashboard(forceRefresh: true)
            }
        }
    }

    private func metricColumns(for width: CGFloat) -> [GridItem] {
        let count = width >= 920 ? 4 : width >= 650 ? 2 : 1
        return Array(
            repeating: GridItem(.flexible(minimum: 0), spacing: 16),
            count: count
        )
    }

    private func summaryColumns(for width: CGFloat) -> [GridItem] {
        let count = width >= 760 ? 3 : 1
        return Array(
            repeating: GridItem(.flexible(minimum: 0), spacing: 16),
            count: count
        )
    }
}

private struct DashboardHeader: View {
    let generatedAt: String
    let isRefreshing: Bool
    let refresh: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Selamat datang kembali")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DashboardTheme.orange)
                Text("Ringkasan bisnis")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("Pantau penjualan, transaksi, dan kesehatan stok dalam satu tampilan.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 7) {
                Circle()
                    .fill(DashboardTheme.green)
                    .frame(width: 7, height: 7)
                Text("Data tersinkron")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Button(action: refresh) {
                if isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(isRefreshing)
            .help("Perbarui data")

            VStack(alignment: .leading, spacing: 2) {
                Text("Terakhir diperbarui")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.tertiary)
                Text(generatedAt.dashboardDate)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 108, alignment: .leading)
        }
    }
}

private struct DashboardLoadingView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 9) {
                    loadingBar(width: 120, height: 10)
                    loadingBar(width: 260, height: 28)
                    loadingBar(width: 390, height: 12)
                }

                loadingPanel(height: 142)

                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible(), spacing: 16),
                        count: 4
                    ),
                    spacing: 16
                ) {
                    ForEach(0..<4, id: \.self) { _ in
                        loadingPanel(height: 158)
                    }
                }

                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible(), spacing: 16),
                        count: 3
                    ),
                    spacing: 16
                ) {
                    ForEach(0..<3, id: \.self) { _ in
                        loadingPanel(height: 132)
                    }
                }

                HStack(spacing: 16) {
                    loadingPanel(height: 300)
                    loadingPanel(height: 300)
                        .frame(maxWidth: 410)
                }
            }
            .padding(28)
            .frame(maxWidth: 1380)
            .frame(maxWidth: .infinity)
        }
        .overlay(alignment: .topTrailing) {
            ProgressView()
                .controlSize(.small)
                .padding(28)
        }
        .accessibilityLabel("Memuat data dashboard")
    }

    private func loadingPanel(height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 18)
            .fill(Color.primary.opacity(0.045))
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(DashboardTheme.border)
            )
    }

    private func loadingBar(width: CGFloat, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: height / 2)
            .fill(Color.primary.opacity(0.065))
            .frame(width: width, height: height)
    }
}

private struct BusinessPulseCard: View {
    let dashboard: DashboardStats

    private var targetProgress: Double {
        min(max(Double(dashboard.todayTransactions) / 100, 0), 1)
    }

    var body: some View {
        DashboardCard {
            HStack(spacing: 26) {
                VStack(alignment: .leading, spacing: 15) {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(DashboardTheme.green)
                            .frame(width: 7, height: 7)
                            .shadow(color: DashboardTheme.green.opacity(0.6), radius: 5)
                        Text("PERFORMA HARI INI")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.2)
                            .foregroundStyle(.secondary)
                    }

                    Text(dashboard.todaySales.rupiah)
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .minimumScaleFactor(0.7)

                    HStack(spacing: 10) {
                        ChangeBadge(value: dashboard.salesChangePercentage)
                        Text("Pendapatan berjalan dari \(dashboard.todayTransactions) transaksi")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Divider()
                    .frame(height: 115)

                VStack(alignment: .leading, spacing: 13) {
                    HStack {
                        Text("Aktivitas 7 hari")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(dashboard.lastSevenDays.map(\.sales).reduce(0, +).compactCurrency)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DashboardTheme.orange)
                    }

                    if dashboard.lastSevenDays.contains(where: { $0.sales > 0 }) {
                        Chart(dashboard.lastSevenDays) { day in
                            AreaMark(
                                x: .value("Hari", day.dayLabel),
                                y: .value("Penjualan", day.sales)
                            )
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [DashboardTheme.orange.opacity(0.28), .clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )

                            LineMark(
                                x: .value("Hari", day.dayLabel),
                                y: .value("Penjualan", day.sales)
                            )
                            .foregroundStyle(DashboardTheme.orange)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        }
                        .chartXAxis(.hidden)
                        .chartYAxis(.hidden)
                        .frame(height: 78)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "chart.line.flattrend.xyaxis")
                            Text("Belum ada aktivitas penjualan")
                        }
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, minHeight: 78)
                    }
                }
                .frame(maxWidth: .infinity)

                Divider()
                    .frame(height: 115)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Target transaksi")
                        .font(.subheadline.weight(.semibold))
                    Text("\(dashboard.todayTransactions) / 100")
                        .font(.system(size: 23, weight: .bold, design: .rounded))
                    ProgressView(value: targetProgress)
                        .tint(DashboardTheme.green)
                    Text("\(Int(targetProgress * 100))% target harian tercapai")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 190, alignment: .leading)
            }
            .padding(.vertical, 4)
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color
    var change: Double?
    let caption: String

    var body: some View {
        DashboardCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(tint)
                        .frame(width: 36, height: 36)
                        .background(tint.opacity(0.13))
                        .clipShape(RoundedRectangle(cornerRadius: 11))

                    Spacer()

                    Image(systemName: "arrow.up.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.tertiary)
                }

                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.caption.weight(.semibold))
                        Text(caption)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if let change {
                        ChangeBadge(value: change)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 3)
                .fill(tint)
                .frame(width: 3, height: 54)
                .opacity(0.72)
                .padding(.leading, 1)
        }
        .frame(minHeight: 158)
    }
}

private struct ChangeBadge: View {
    let value: Double

    var body: some View {
        Label(
            "\(abs(value), specifier: "%.1f")%",
            systemImage: value >= 0 ? "arrow.up.right" : "arrow.down.right"
        )
        .font(.system(size: 10, weight: .bold))
        .foregroundStyle(value >= 0 ? DashboardTheme.green : DashboardTheme.red)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background((value >= 0 ? DashboardTheme.green : DashboardTheme.red).opacity(0.11))
        .clipShape(Capsule())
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
            if days.contains(where: { $0.sales > 0 }) {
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
            } else {
                DashboardEmptyState(text: "Belum ada penjualan dalam 7 hari terakhir")
                    .frame(height: 235)
            }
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
            if days.contains(where: { $0.transactionCount > 0 }) {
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
            } else {
                DashboardEmptyState(text: "Belum ada volume transaksi")
                    .frame(height: 180)
            }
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
        .background(
            ZStack {
                DashboardTheme.card
                LinearGradient(
                    colors: [Color.white.opacity(0.018), .clear],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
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
        for format in [
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSSSSS",
            "yyyy-MM-dd'T'HH:mm:ss.SSS",
            "yyyy-MM-dd'T'HH:mm:ss"
        ] {
            localFormatter.dateFormat = format
            if let date = localFormatter.date(from: self) {
                return date
            }
        }
        return nil
    }
}
