# BrewLedger Frontend Development Roadmap

Dokumen ini berisi rekomendasi pengembangan frontend macOS/iOS BrewLedger.
Fokusnya adalah pengalaman operasional yang stabil untuk role `MANAGEMENT`,
`KASIR`, dan `GUDANG`.

## 1. Prioritas Utama

| Prioritas | Area | Alasan |
|---|---|---|
| P0 | Integrasi shift management end-to-end | Kasir tidak bisa checkout tanpa shift aktif |
| P0 | UX checkout kasir | Area paling sering dipakai dan paling sensitif terhadap error |
| P0 | Error handling dan empty state | Backend bisnis sering mengembalikan `403`, `409`, `422` |
| P1 | Approval workspace | Management/Gudang perlu memproses request dengan cepat |
| P1 | Inventory workflow | Gudang perlu update stok dan melihat audit stok |
| P1 | Reports UX | Management butuh insight, bukan hanya tabel mentah |
| P2 | Offline/resilience | Kasir butuh pengalaman lebih aman saat koneksi tidak stabil |
| P2 | Realtime dashboard | Dapur, approval, dan stok menipis lebih cepat terlihat |

## 2. Role-Based Navigation

Menu harus mengikuti permission backend.

Role `KASIR`:

- Produk/POS.
- Manajemen Meja.
- Pengaturan.

Role `GUDANG`:

- Dashboard Gudang.
- Bahan Baku.
- Riwayat Stok.
- Pengajuan Update Stok.
- Persetujuan.

Role `MANAGEMENT`:

- Dashboard.
- Produk.
- Bahan Baku.
- Supplier.
- Persetujuan.
- Manajemen Shift.
- Monitor Orderan.
- Manajemen Meja.
- Laporan.
- Log Audit.
- Manajemen User.
- Pengaturan.

Acceptance criteria:

- Menu shift hanya muncul untuk `MANAGEMENT`.
- Kasir tidak melihat tombol buka/tutup shift.
- Gudang tidak melihat manajemen meja.
- Permission error `403` ditampilkan dengan pesan ramah.

## 3. POS Kasir

Yang perlu dikembangkan:

- Mode transaksi jelas: `DINE_IN` dan `TAKE_AWAY`.
- Pilih meja wajib untuk `DINE_IN`.
- Validasi cash received di frontend.
- Diskon dengan catatan.
- Receipt preview setelah checkout.
- Tombol cetak/export struk.
- Riwayat transaksi kasir login.
- State kasir tanpa shift dibuat jelas: "Menunggu Manajemen membuka shift".

Acceptance criteria:

- Tombol bayar disabled jika shift belum `OPEN`.
- Modal checkout tidak bisa submit jika cash kurang.
- Setelah checkout sukses, cart kosong dan catalog refresh.
- Jika stok kurang, pesan menyebut produk/bahan yang bermasalah.
- Jika idempotency retry terjadi, UI tidak membuat transaksi ganda.

## 4. Manajemen Shift

Menu ini sudah ada, tetapi masih bisa dikembangkan.

Pengembangan lanjutan:

- Filter role: Semua, Kasir, Gudang.
- Filter status: Aktif, Tidak Aktif, Semua.
- Search user.
- Riwayat shift per user.
- Detail shift: transaksi selama shift, expected cash, cash difference.
- Warning jika menutup shift dengan selisih kas besar.

Acceptance criteria:

- Management bisa membuka shift kasir/gudang.
- Management bisa menutup shift aktif.
- UI menampilkan error `409` jika user sudah punya shift aktif.
- UI refresh setelah open/close shift.

## 5. Gudang dan Inventory

Yang perlu dikembangkan:

- Workspace gudang berbasis tugas: stok menipis, request masuk, movement terbaru.
- Form update stok dengan tipe `PENAMBAHAN` atau `KOREKSI`.
- Detail bahan baku: histori movement, supplier, purchase price, pack size, cost price.
- Low stock alert yang mudah dipindai.
- Quick action untuk kontak kasir/management jika stok kritis.

Acceptance criteria:

- Gudang bisa melihat bahan stok rendah.
- Gudang bisa membuat stock request/update request.
- Movement stok tampil setelah request complete.
- UI menjelaskan status request: Requested, Processing, Completed, Rejected.

## 6. Approval Workspace

Persetujuan sebaiknya menjadi inbox kerja, bukan sekadar list.

Fitur:

- Tab berdasarkan status: Pending, Approved, Rejected.
- Filter `targetRole`.
- Detail payload approval yang terbaca manusia.
- Approve/reject dengan reason.
- Badge jumlah pending di sidebar.
- Proteksi UI untuk self-processing.

Acceptance criteria:

- Tombol approve/reject hanya aktif untuk role `targetRole`.
- User pembuat request tidak melihat tombol proses request sendiri.
- Error `403` ditampilkan: "Anda tidak memiliki izin untuk memproses pengajuan ini."

## 7. Products dan HPP

Pengembangan yang disarankan:

- Product form menampilkan calculated HPP realtime dari recipe.
- Perbandingan selling price vs recommended selling price.
- Warning margin negatif atau terlalu rendah.
- Recipe editor dengan unit bahan baku.
- Duplicate product untuk mempercepat input menu.

Acceptance criteria:

- Jika `useCustomHpp = false`, UI menjelaskan HPP dihitung dari recipe.
- Jika `useCustomHpp = true`, custom HPP wajib valid.
- Margin dan recommended price tampil sebelum submit.

## 8. Tables dan Kitchen Order

Fitur meja:

- Layout meja visual per area.
- Status meja realtime.
- Quick status: available, occupied, reserved, cleaning.
- Link dari transaksi dine-in ke meja.

Fitur kitchen:

- Kitchen board: Waiting, Processing, Ready, Served.
- Timer durasi order.
- Filter cashier/table.
- Sound/notification untuk order baru.

Acceptance criteria:

- Checkout dine-in mengubah meja menjadi occupied.
- Order dapur muncul setelah transaksi.
- Status kitchen bisa diubah dan refresh di POS/monitor.

## 9. Reports

Frontend laporan perlu lebih decision-oriented.

Fitur:

- Filter tanggal cepat: hari ini, 7 hari, bulan ini.
- Sales trend chart.
- Best seller.
- Gross sales, discount, tax, net sales.
- Inventory valuation.
- Purchase analysis.
- Export CSV.

Acceptance criteria:

- CSV download menampilkan file valid.
- Empty report menampilkan empty state, bukan layar kosong.
- Semua angka rupiah konsisten.

## 10. Offline dan Resilience

Untuk POS, koneksi bisa tidak stabil. Frontend perlu guardrail.

Rekomendasi:

- Idempotency key sudah dibuat per checkout.
- Tambahkan retry hanya untuk network failure, bukan `422`/`403`.
- Simpan draft cart lokal.
- Tampilkan status koneksi backend.
- Jangan menyimpan checkout offline penuh sebelum backend siap reconciliation.

Acceptance criteria:

- Jika request timeout, user bisa retry tanpa transaksi ganda.
- Jika token expired, app kembali ke login.
- Jika backend down, UI menampilkan status jelas.

## 11. Notification dan Realtime

Jika backend menyediakan SSE/WebSocket, frontend dapat menambahkan:

- Badge pending approval.
- Badge kitchen waiting.
- Alert low stock.
- Refresh otomatis shift status kasir setelah Management membuka shift.

Fallback:

- Polling setiap 30 sampai 60 detik untuk dashboard ringan.
- Manual refresh tetap tersedia.

## 12. Accessibility dan UX Polish

Hal yang perlu dijaga:

- Semua tombol utama punya label jelas.
- Loading state tidak menghapus data lama.
- Empty state menjelaskan aksi berikutnya.
- Error bisnis tampil dekat konteksnya.
- Format uang dan tanggal konsisten.
- Keyboard navigation untuk POS.

## 13. Test Plan Frontend

Unit/contract test:

- Role navigation matrix.
- Decode response backend documented shape.
- Encode checkout payload.
- Encode open shift payload.
- Decode stock request dan approval.

View model test:

- Kasir tanpa shift tidak bisa checkout.
- Cart tidak bisa melebihi `maximumOrderQuantity`.
- Approval self-processing tidak menampilkan action.
- Shift management match user dengan shift aktif.

UI/manual test:

1. Login Management.
2. Buka shift kasir.
3. Login Kasir.
4. Checkout dine-in cash.
5. Lihat meja berubah occupied.
6. Lihat kitchen order muncul.
7. Login Management.
8. Tutup shift.
9. Login Kasir.
10. Pastikan bayar disabled.

## 14. Dependency ke Backend

Frontend perlu backend menyelesaikan:

- `POST /api/cashier-shifts/open?userId={id}`.
- `GET /api/cashier-shifts/current` dengan response kosong konsisten.
- `POST /api/transactions` dengan `Idempotency-Key`.
- `GET /api/approvals?targetRole=...`.
- `GET /api/users/online?role=GUDANG`.
- CSV export reports.
- Kitchen order status update.

Jika endpoint berubah, update model Swift dan contract test di
`BrewLedgerTests`.

