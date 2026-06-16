import SwiftUI

struct ActivityLogsView: View {
    @StateObject private var viewModel = ActivityLogViewModel()
    @State private var searchText = ""

    private var filteredLogs: [ActivityLog] {
        viewModel.activityLogs.filter { log in
            searchText.isEmpty
                || log.username.localizedCaseInsensitiveContains(searchText)
                || log.action.localizedCaseInsensitiveContains(searchText)
                || log.details.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ModernPage(
            title: "Log Audit",
            subtitle: "Pantau riwayat aktivitas dan perubahan kritis di sistem"
        ) {
            Button {
                Task { await viewModel.load() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
        } content: {
            ModernCard {
                SearchField(
                    prompt: "Cari berdasarkan nama pengguna, aksi, atau detail...",
                    text: $searchText
                )
            }

            if viewModel.isLoading && viewModel.activityLogs.isEmpty {
                LoadingCard(text: "Memuat log audit...")
            } else if let error = viewModel.errorMessage, viewModel.activityLogs.isEmpty {
                ErrorCard(message: error) { Task { await viewModel.load() } }
            } else if filteredLogs.isEmpty {
                EmptyCard(
                    title: "Log tidak ditemukan",
                    message: "Tidak ada catatan aktivitas yang cocok dengan pencarian Anda.",
                    icon: "clock.arrow.circlepath"
                )
            } else {
                ModernCard(
                    title: "Daftar Aktivitas",
                    subtitle: "\(filteredLogs.count) riwayat audit ditampilkan"
                ) {
                    VStack(spacing: 0) {
                        ActivityLogsHeader()
                        Divider()

                        ForEach(filteredLogs) { log in
                            ActivityLogRow(log: log)
                            if log.id != filteredLogs.last?.id {
                                Divider()
                            }
                        }
                    }
                }
            }
        }
        .task {
            await viewModel.load()
        }
    }
}

private struct ActivityLogsHeader: View {
    var body: some View {
        HStack(spacing: 12) {
            Text("Waktu Kejadian").font(.caption2.bold()).foregroundStyle(.secondary).frame(width: 140, alignment: .leading)
            Text("Pengguna").font(.caption2.bold()).foregroundStyle(.secondary).frame(width: 120, alignment: .leading)
            Text("Aksi").font(.caption2.bold()).foregroundStyle(.secondary).frame(width: 180, alignment: .leading)
            Text("Detail Aktivitas").font(.caption2.bold()).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 8)
    }
}

private struct ActivityLogRow: View {
    let log: ActivityLog

    var body: some View {
        HStack(spacing: 12) {
            Text(log.createdAt.apiDisplayDate)
                .font(.caption)
                .frame(width: 140, alignment: .leading)

            Text(log.username)
                .font(.subheadline.weight(.medium))
                .frame(width: 120, alignment: .leading)

            StatusPill(text: log.action.replacingOccurrences(of: "_", with: " "), color: actionColor)
                .frame(width: 180, alignment: .leading)

            Text(log.details)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 12)
    }

    private var actionColor: Color {
        switch log.action {
        case "VOID_TRANSACTION":
            return .red
        case "RECEIVE_PURCHASE_ORDER":
            return .green
        case "SUBMIT_PURCHASE_ORDER", "CREATE_PURCHASE_ORDER":
            return .blue
        case "APPROVE_PURCHASE_ORDER":
            return .green
        case "REJECT_PURCHASE_ORDER":
            return .orange
        case "ADJUST_STOCK":
            return .purple
        default:
            return .gray
        }
    }
}
