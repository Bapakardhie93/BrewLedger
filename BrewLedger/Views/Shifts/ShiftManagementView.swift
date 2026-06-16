import SwiftUI

struct ShiftManagementView: View {
    @StateObject private var viewModel = ShiftManagementViewModel()
    @State private var searchText = ""
    @State private var roleFilter = "Semua"
    @State private var statusFilter = "Semua"
    @State private var openingUser: UserResponse?
    @State private var closingShift: CashierShiftResponse?

    private var filteredUsers: [UserResponse] {
        viewModel.shiftEligibleUsers.filter { user in
            let hasActiveShift = viewModel.activeShift(for: user) != nil
            let matchesSearch = searchText.isEmpty
                || user.fullName.localizedCaseInsensitiveContains(searchText)
                || user.username.localizedCaseInsensitiveContains(searchText)
            let matchesRole = roleFilter == "Semua" || user.normalizedRole == roleFilter
            let matchesStatus = statusFilter == "Semua"
                || (statusFilter == "Aktif" && hasActiveShift)
                || (statusFilter == "Tidak Aktif" && !hasActiveShift)
            return matchesSearch && matchesRole && matchesStatus
        }
    }

    var body: some View {
        ModernPage(
            title: "Manajemen Shift",
            subtitle: "Manajemen menentukan user Kasir atau Gudang yang shift-nya boleh aktif"
        ) {
            Button {
                Task { await viewModel.load() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
        } content: {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 205), spacing: 14)],
                spacing: 14
            ) {
                StatTile(
                    title: "User Shift",
                    value: "\(viewModel.shiftEligibleUsers.count)",
                    icon: "person.2.fill",
                    tint: .blue
                )
                StatTile(
                    title: "Shift Aktif",
                    value: "\(viewModel.shifts.filter(\.isOpen).count)",
                    icon: "clock.badge.checkmark.fill",
                    tint: .green
                )
                StatTile(
                    title: "Menunggu Aktivasi",
                    value: "\(viewModel.shiftEligibleUsers.filter { viewModel.activeShift(for: $0) == nil }.count)",
                    icon: "person.badge.clock",
                    tint: .orange
                )
            }

            if let error = viewModel.errorMessage {
                ShiftBanner(message: error, color: .red, icon: "xmark.octagon.fill")
            }
            if let success = viewModel.successMessage {
                ShiftBanner(message: success, color: .green, icon: "checkmark.circle.fill")
            }

            ModernCard {
                HStack(spacing: 12) {
                    SearchField(prompt: "Cari nama atau username", text: $searchText)
                    Picker("Role", selection: $roleFilter) {
                        Text("Semua").tag("Semua")
                        Text("Kasir").tag("KASIR")
                        Text("Gudang").tag("GUDANG")
                    }
                    .frame(width: 160)
                    Picker("Status", selection: $statusFilter) {
                        Text("Semua").tag("Semua")
                        Text("Aktif").tag("Aktif")
                        Text("Tidak Aktif").tag("Tidak Aktif")
                    }
                    .frame(width: 170)
                }
            }

            content
        }
        .task { await viewModel.load() }
        .sheet(item: $openingUser) { user in
            OpenManagedShiftView(user: user, viewModel: viewModel) {
                openingUser = nil
            }
        }
        .sheet(item: $closingShift) { shift in
            CloseManagedShiftView(shift: shift, viewModel: viewModel) {
                closingShift = nil
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.users.isEmpty {
            LoadingCard(text: "Memuat user dan shift...")
        } else if filteredUsers.isEmpty {
            EmptyCard(
                title: "User shift tidak ditemukan",
                message: "Coba ubah pencarian atau filter role.",
                icon: "person.crop.circle.badge.questionmark"
            )
        } else {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 360, maximum: 540), spacing: 14)],
                spacing: 14
            ) {
                ForEach(filteredUsers) { user in
                    ManagedShiftUserCard(
                        user: user,
                        activeShift: viewModel.activeShift(for: user),
                        isProcessing: viewModel.processingUserID == user.id
                            || viewModel.activeShift(for: user).map { viewModel.processingShiftID == $0.id } == true,
                        open: { openingUser = user },
                        close: { shift in closingShift = shift }
                    )
                }
            }
        }
    }
}

private struct ManagedShiftUserCard: View {
    let user: UserResponse
    let activeShift: CashierShiftResponse?
    let isProcessing: Bool
    let open: () -> Void
    let close: (CashierShiftResponse) -> Void

    var body: some View {
        ModernCard {
            HStack(alignment: .top, spacing: 13) {
                Text(user.fullName.initials)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(
                        LinearGradient(
                            colors: [AppTheme.orange, AppTheme.red],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 4) {
                    Text(user.fullName).font(.headline)
                    Text("@\(user.username)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                StatusPill(
                    text: activeShift == nil ? "Belum Shift" : "OPEN",
                    color: activeShift == nil ? .orange : .green
                )
            }

            HStack {
                Label(user.normalizedRole.capitalized, systemImage: roleIcon)
                    .font(.caption)
                Spacer()
                Label(user.active ? "Akun aktif" : "Akun nonaktif", systemImage: user.active ? "checkmark.shield" : "person.slash")
                    .font(.caption)
                    .foregroundStyle(user.active ? .green : .red)
            }

            if let activeShift {
                VStack(alignment: .leading, spacing: 6) {
                    Label(activeShift.openedAt?.apiDisplayDate ?? "Waktu buka tidak tersedia", systemImage: "clock")
                    Label(activeShift.openingCash?.idr ?? "Kas pembuka tidak tersedia", systemImage: "banknote")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            } else {
                Text("Shift user ini belum aktif. Kasir/Gudang tidak dapat menjalankan alur yang membutuhkan shift sampai Manajemen mengaktifkan.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            HStack {
                Spacer()
                if let activeShift {
                    Button {
                        close(activeShift)
                    } label: {
                        Label("Tutup Shift", systemImage: "lock.fill")
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                    .disabled(isProcessing)
                } else {
                    Button {
                        open()
                    } label: {
                        if isProcessing {
                            ProgressView().controlSize(.small)
                        } else {
                            Label("Aktifkan Shift", systemImage: "lock.open.fill")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.orange)
                    .disabled(!user.active || isProcessing)
                }
            }
        }
    }

    private var roleIcon: String {
        switch user.normalizedRole {
        case "KASIR": return "cart.fill"
        case "GUDANG": return "shippingbox.fill"
        default: return "person.fill"
        }
    }
}

private struct OpenManagedShiftView: View {
    @Environment(\.dismiss) private var dismiss
    let user: UserResponse
    @ObservedObject var viewModel: ShiftManagementViewModel
    let completed: () -> Void

    @State private var openingCash: Double?
    @State private var notes = ""

    var body: some View {
        ShiftFormContainer(
            title: "Aktifkan Shift",
            subtitle: "\(user.fullName) - \(user.normalizedRole.capitalized)"
        ) {
            RupiahTextField(title: "Kas pembuka", value: $openingCash)
            TextField("Catatan izin shift (opsional)", text: $notes)
        } footer: {
            Button("Batal") { dismiss() }
            Spacer()
            Button {
                Task {
                    await viewModel.openShift(
                        for: user,
                        openingCash: openingCash ?? 0,
                        notes: notes
                    )
                    if viewModel.errorMessage == nil {
                        completed()
                    }
                }
            } label: {
                if viewModel.processingUserID == user.id {
                    ProgressView().controlSize(.small)
                } else {
                    Text("Aktifkan")
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.orange)
            .disabled(viewModel.processingUserID == user.id)
        }
    }
}

private struct CloseManagedShiftView: View {
    @Environment(\.dismiss) private var dismiss
    let shift: CashierShiftResponse
    @ObservedObject var viewModel: ShiftManagementViewModel
    let completed: () -> Void

    @State private var closingCash: Double?
    @State private var notes = ""

    var body: some View {
        ShiftFormContainer(
            title: "Tutup Shift",
            subtitle: shift.cashierName ?? shift.cashierUsername ?? "Shift #\(shift.id)"
        ) {
            RupiahTextField(title: "Kas penutup", value: $closingCash)
            TextField("Catatan penutupan (opsional)", text: $notes)
        } footer: {
            Button("Batal") { dismiss() }
            Spacer()
            Button {
                Task {
                    await viewModel.closeShift(
                        shift,
                        closingCash: closingCash ?? 0,
                        notes: notes
                    )
                    if viewModel.errorMessage == nil {
                        completed()
                    }
                }
            } label: {
                if viewModel.processingShiftID == shift.id {
                    ProgressView().controlSize(.small)
                } else {
                    Text("Tutup Shift")
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(viewModel.processingShiftID == shift.id)
        }
    }
}

private struct ShiftFormContainer<FormContent: View, Footer: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let formContent: FormContent
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            SheetFormHeader(title: title, subtitle: subtitle)
            Divider()
            Form {
                formContent
            }
            .formStyle(.grouped)
            .padding(10)
            Divider()
            HStack(content: { footer })
                .padding(20)
        }
        .frame(width: 500, height: 330)
    }
}

private struct ShiftBanner: View {
    let message: String
    let color: Color
    let icon: String

    var body: some View {
        HStack {
            Image(systemName: icon)
            Text(message).font(.subheadline)
            Spacer()
        }
        .foregroundStyle(color)
        .padding(14)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private extension String {
    var initials: String {
        split(separator: " ")
            .prefix(2)
            .compactMap(\.first)
            .map(String.init)
            .joined()
            .uppercased()
    }
}
