# BrewLedger Backend Development Roadmap

Dokumen ini berisi rekomendasi pengembangan backend BrewLedger setelah audit
frontend macOS. Tujuannya bukan hanya "endpoint bisa dipanggil", tetapi sistem
lebih aman, mudah diaudit, dan siap dipakai operasional harian.

## 1. Prioritas Utama

| Prioritas | Area | Alasan |
|---|---|---|
| P0 | Shift management oleh Management | Checkout kasir bergantung langsung pada shift aktif |
| P0 | Atomic POS checkout | Mencegah stok/transaksi/meja/kitchen order tidak sinkron |
| P0 | Permission dan error contract | Menghindari `500` untuk kasus bisnis biasa |
| P1 | Approval terpusat | Mengamankan aksi sensitif seperti void, stock adjustment, bahan baru |
| P1 | Inventory audit trail | Semua perubahan stok harus bisa ditelusuri |
| P1 | Reporting dan export | Kebutuhan management untuk audit operasional |
| P2 | Notification/realtime | Mempercepat respon gudang, dapur, dan kasir |
| P2 | Observability | Memudahkan debugging production |

## 2. Shift Management

Backend perlu menjadikan `MANAGEMENT` sebagai satu-satunya role yang membuka
dan menutup shift user operasional.

Endpoint wajib:

```http
GET  /api/cashier-shifts
GET  /api/cashier-shifts/current
GET  /api/cashier-shifts/{id}
POST /api/cashier-shifts/open?userId={targetUserId}
POST /api/cashier-shifts/{id}/close
```

Aturan:

- `KASIR` dan `GUDANG` tidak boleh open/close shift sendiri.
- Target user open shift hanya boleh role `KASIR` atau `GUDANG`.
- Satu user hanya boleh punya satu shift `OPEN`.
- Checkout `KASIR` tanpa shift `OPEN` wajib ditolak `422`.
- Close shift menghitung `expectedCash` dan `cashDifference`.

Acceptance criteria:

- Management dapat membuka shift kasir.
- Kasir langsung bisa checkout setelah shift dibuka.
- Kasir tidak bisa checkout setelah shift ditutup.
- Percobaan membuka dua shift aktif untuk user sama mengembalikan `409`.
- Semua open/close shift masuk activity log.

## 3. POS Checkout Atomic

Checkout harus diproses dalam satu database transaction.

Operasi atomic:

1. Validasi shift `OPEN`.
2. Validasi meja jika `DINE_IN`.
3. Validasi produk aktif.
4. Validasi stok resep cukup.
5. Hitung ulang subtotal, pajak, diskon, dan total di backend.
6. Simpan transaction.
7. Simpan transaction items.
8. Kurangi stok bahan baku.
9. Buat stock movement.
10. Buat kitchen order jika produk perlu diproses dapur.
11. Update status meja.
12. Commit.

Endpoint canonical:

```http
POST /api/transactions
Idempotency-Key: <uuid>
```

Alias sementara:

```http
POST /api/pos/checkout
```

Acceptance criteria:

- Request dengan `Idempotency-Key` sama tidak membuat transaksi ganda.
- Jika stok kurang, tidak ada data transaksi parsial.
- Jika update meja gagal, transaksi ikut rollback.
- Backend tidak mempercayai total dari frontend.

## 4. Inventory dan Stock Movement

Setiap perubahan stok wajib menghasilkan audit trail.

Sumber perubahan stok:

- POS sale consumption.
- Purchase order receive.
- Stock request complete.
- Manual stock adjustment.
- Void transaction reversal.

Field minimum stock movement:

```json
{
  "id": 100,
  "ingredientId": 1,
  "ingredientName": "Fresh Milk",
  "movementType": "SALE_CONSUMPTION",
  "quantity": -150.0,
  "stockBefore": 1000.0,
  "stockAfter": 850.0,
  "referenceNumber": "TRX-20260617-0001",
  "movementDate": "2026-06-17T10:00:00",
  "createdBy": "jane.kasir"
}
```

Tambahkan enum movement type:

- `SALE_CONSUMPTION`
- `PURCHASE_RECEIVE`
- `STOCK_REQUEST_COMPLETED`
- `MANUAL_ADJUSTMENT`
- `VOID_REVERSAL`

## 5. Approval Terpusat

Approval sebaiknya menjadi satu gateway untuk aksi sensitif.

Endpoint:

```http
GET  /api/approvals?targetRole=GUDANG
GET  /api/approvals/{id}
POST /api/approvals/{id}/approve
POST /api/approvals/{id}/reject
```

Tipe approval:

- `VOID_TRANSACTION`
- `STOCK_ADJUSTMENT`
- `NEW_INGREDIENT`
- `PURCHASE_ORDER`

Aturan:

- Requester tidak boleh approve/reject request sendiri.
- Processor wajib role sama dengan `targetRole`.
- Approval yang sudah final tidak boleh diproses ulang.
- `payloadJson` harus menyimpan snapshot data saat request dibuat.

Acceptance criteria:

- Self-processing ditolak `403`.
- Role yang salah ditolak `403`.
- Approval final diproses ulang mengembalikan `409`.
- Approve/reject membuat activity log.

## 6. Purchase Order

PO perlu lifecycle jelas:

```text
DRAFT -> SUBMITTED -> APPROVED -> RECEIVED
       -> REJECTED
       -> CANCELLED
```

Endpoint minimum:

```http
GET  /api/purchase-orders
GET  /api/purchase-orders/{id}
GET  /api/purchase-orders/{id}/items
POST /api/purchase-orders
POST /api/purchase-orders/{id}/items
POST /api/purchase-orders/{id}/submit
POST /api/purchase-orders/{id}/receive
```

Saat receive:

- Stok bahan bertambah.
- Stock movement dibuat.
- Harga beli bisa memperbarui `purchasePrice`.
- `costPrice` bisa dihitung ulang dari `purchasePrice / packSize`.

## 7. Reports dan CSV Export

Endpoint laporan perlu stabil untuk kebutuhan management.

```http
GET /api/reports/sales
GET /api/reports/sales/csv
GET /api/reports/purchases
GET /api/reports/purchases/csv
GET /api/reports/inventory
GET /api/reports/inventory/csv
```

Query standar:

- `from`: `yyyy-MM-dd`
- `to`: `yyyy-MM-dd`
- `groupBy`: `DAY`, `WEEK`, `MONTH`

CSV:

- Content-Type: `text/csv; charset=utf-8`
- Gunakan nama file via `Content-Disposition`.

## 8. Activity Log

Semua aksi penting harus terekam.

Event minimum:

- Login sukses/gagal.
- User created/updated/activated/deactivated.
- Shift opened/closed.
- POS checkout.
- Transaction void requested/approved/rejected.
- Stock request created/processed/completed/rejected.
- PO submitted/approved/received.
- Product/ingredient/supplier changed.

Field minimum:

```json
{
  "id": 1,
  "actorUsername": "manager",
  "actorRole": "MANAGEMENT",
  "action": "SHIFT_OPENED",
  "entityType": "CASHIER_SHIFT",
  "entityId": 12,
  "description": "Membuka shift untuk Jane Kasir",
  "createdAt": "2026-06-17T10:00:00"
}
```

## 9. Security Hardening

Rekomendasi:

- Password hashing memakai BCrypt/Argon2.
- Minimum password policy.
- Rate limit login.
- Token expiration 24 jam sesuai dokumentasi.
- Optional refresh token jika nanti mobile sering idle.
- Role permission dites di controller/service.
- Jangan bocorkan stack trace ke response user.

## 10. Realtime dan Notification

Saat sistem sudah stabil, tambahkan realtime agar operasional terasa hidup.

Opsi:

- Server-Sent Events untuk kitchen order dan approval count.
- WebSocket untuk POS/kitchen jika butuh dua arah.
- Polling ringan sebagai fallback.

Event:

- `KITCHEN_ORDER_CREATED`
- `KITCHEN_ORDER_STATUS_CHANGED`
- `STOCK_LOW`
- `APPROVAL_CREATED`
- `SHIFT_OPENED`
- `SHIFT_CLOSED`

## 11. Observability

Tambahkan:

- Request ID per request.
- Structured logging.
- Slow query logging.
- Health check endpoint.
- Metrics dasar: checkout count, error rate, low stock count.

Endpoint:

```http
GET /api/health
```

Response:

```json
{
  "status": "UP",
  "database": "UP",
  "timestamp": "2026-06-17T10:00:00"
}
```

## 12. Test Plan Backend

Jenis test yang disarankan:

- Unit test service untuk kalkulasi HPP, shift cash, dan stock movement.
- Controller test untuk permission matrix.
- Integration test checkout atomic.
- Integration test idempotency.
- Integration test approval self-processing.
- Migration test untuk unique open shift per user.

Minimum scenario:

1. Management buka shift kasir.
2. Kasir checkout dine-in cash.
3. Stok berkurang.
4. Kitchen order dibuat.
5. Meja berubah occupied.
6. Request checkout sama diulang dengan idempotency key yang sama.
7. Transaksi tidak terduplikasi.
8. Management tutup shift.
9. Kasir checkout lagi dan ditolak `422`.

