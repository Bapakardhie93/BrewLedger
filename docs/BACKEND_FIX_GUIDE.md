# BrewLedger Backend Fix Guide

Dokumen ini adalah handoff audit frontend BrewLedger per 16 Juni 2026.
Fokus utama: backend perlu menyesuaikan kontrak API dengan frontend macOS
terbaru, terutama alur **Manajemen Shift**: role `MANAGEMENT` menentukan user
`KASIR` atau `GUDANG` mana yang boleh aktif shift.

## 1. Prioritas Implementasi

Urutan prioritas yang disarankan:

1. Implementasikan shift activation oleh `MANAGEMENT` untuk target user
   `KASIR`/`GUDANG`.
2. Larang `KASIR` dan `GUDANG` membuka atau menutup shift sendiri.
3. Pastikan checkout POS hanya berhasil jika kasir memiliki shift `OPEN`.
4. Stabilkan kontrak `GET /api/cashier-shifts/current` dan
   `GET /api/cashier-shifts`.
5. Pastikan `POST /api/transactions` dan alias `POST /api/pos/checkout`
   menerima payload frontend dan mendukung `Idempotency-Key`.
6. Samakan format error API untuk permission, validasi bisnis, stok, shift,
   dan state conflict.
7. Stabilkan stock request, approval, meja, kitchen order, dan audit trail stok.

## 2. Kontrak Umum API

Semua endpoint selain login harus menerima:

```http
Authorization: Bearer <jwt-token>
Accept: application/json
Content-Type: application/json
```

Format error standar:

```json
{
  "success": false,
  "message": "Pesan error yang dapat ditampilkan kepada pengguna"
}
```

Untuk validasi per field, backend boleh menambahkan:

```json
{
  "success": false,
  "message": "Data tidak valid",
  "errors": {
    "openingCash": [
      "Opening cash tidak boleh negatif"
    ]
  }
}
```

Status code yang wajib konsisten:

| Status | Kondisi |
|---|---|
| `400 Bad Request` | Payload salah, query/body mismatch, JSON invalid |
| `401 Unauthorized` | Token hilang, tidak valid, atau kedaluwarsa |
| `403 Forbidden` | Token valid tetapi role tidak memiliki izin |
| `404 Not Found` | Resource tidak ditemukan |
| `409 Conflict` | Konflik state, misal user sudah punya shift aktif |
| `422 Unprocessable Entity` | Validasi bisnis gagal |
| `500 Internal Server Error` | Error server tidak terduga saja |

Jangan mengembalikan generic `"Internal Server Error"` untuk permission,
validasi stok, shift belum aktif, atau state transition.

## 3. Role dan Permission

Role frontend:

- `MANAGEMENT`
- `GUDANG`
- `KASIR`
- `ADMIN`

Prefix `ROLE_` boleh dipakai di Spring Security/JWT, tetapi response API harus
tetap mengirim nama role canonical tanpa prefix.

### Permission Minimum

| Fitur | MANAGEMENT | GUDANG | KASIR |
|---|---:|---:|---:|
| Melihat semua user | Ya | Ya/opsional | Ya/opsional |
| Manajemen user | Ya | Tidak | Tidak |
| Melihat user online | Ya | Ya | Ya |
| Melihat warehouse | Ya | Ya | Tidak |
| Stock request | Ya | Ya | Tidak |
| Approval terpusat | Ya | Ya sesuai targetRole | Tidak |
| POS catalog | Ya | Tidak | Ya |
| Checkout POS | Opsional | Tidak | Ya, wajib shift OPEN |
| Melihat shift aktif sendiri | Ya | Ya | Ya |
| Membuka/menutup shift user | Ya | Tidak | Tidak |
| Melihat semua shift | Ya | Tidak | Tidak |
| Melihat/meubah meja | Ya | Tidak | Ya |
| Reports dan activity logs | Ya | Tidak | Tidak |

## 4. Manajemen Shift

Frontend terbaru memiliki menu **Manajemen Shift** hanya untuk role
`MANAGEMENT`. Menu ini mengambil daftar user, daftar shift, lalu memberi tombol
aktif/nonaktif shift untuk user target.

### 4.1 Ringkasan Endpoint Shift

| Method | Endpoint | Role | Fungsi |
|---|---|---|---|
| `GET` | `/api/cashier-shifts` | MANAGEMENT | Daftar semua shift |
| `GET` | `/api/cashier-shifts/current` | Login | Shift aktif user login |
| `GET` | `/api/cashier-shifts/{id}` | MANAGEMENT/pemilik | Detail shift |
| `POST` | `/api/cashier-shifts/open` | MANAGEMENT | Membuka shift target user |
| `POST` | `/api/cashier-shifts/{id}/close` | MANAGEMENT | Menutup shift target user |

`KASIR` dan `GUDANG` tidak boleh membuka atau menutup shift sendiri.

### 4.2 Buka Shift Untuk User Target

```http
POST /api/cashier-shifts/open?userId={targetUserId}
Authorization: Bearer <JWT_TOKEN_MANAGEMENT>
Content-Type: application/json
```

Request:

```json
{
  "userId": 3,
  "openingCash": 100000.0,
  "notes": "Shift pagi kasir outlet"
}
```

Backend wajib menerima `userId` dari query param dan/atau body. Jika keduanya
ada dan nilainya berbeda, kembalikan `400 Bad Request`.

Validasi:

- Requester wajib role `MANAGEMENT`.
- `userId` wajib mengarah ke user aktif.
- Role target hanya boleh `KASIR` atau `GUDANG`.
- Target user tidak boleh punya shift `OPEN`.
- `openingCash` tidak boleh negatif.
- Untuk target role `GUDANG`, `openingCash` boleh `0`.

Response sukses `201 Created` atau `200 OK`:

```json
{
  "id": 12,
  "cashierId": 3,
  "cashierName": "Jane Kasir",
  "cashierUsername": "jane.kasir",
  "cashierRole": "KASIR",
  "openingCash": 100000.0,
  "closingCash": null,
  "expectedCash": null,
  "cashDifference": null,
  "openedAt": "2026-06-16T09:00:00",
  "closedAt": null,
  "status": "OPEN",
  "notes": "Shift pagi kasir outlet"
}
```

Error yang diharapkan:

```http
409 Conflict
```

```json
{
  "success": false,
  "message": "User target sudah memiliki shift aktif."
}
```

### 4.3 Tutup Shift Oleh Management

```http
POST /api/cashier-shifts/{id}/close
Authorization: Bearer <JWT_TOKEN_MANAGEMENT>
Content-Type: application/json
```

Request:

```json
{
  "closingCash": 250000.0,
  "notes": "Shift ditutup oleh supervisor"
}
```

Validasi:

- Requester wajib role `MANAGEMENT`.
- Shift harus ada.
- Shift harus masih `OPEN`.
- `closingCash` tidak boleh negatif.

Kalkulasi:

```text
expectedCash = openingCash + totalCashTransactionDuringShift
cashDifference = closingCash - expectedCash
```

Response `200 OK`:

```json
{
  "id": 12,
  "cashierId": 3,
  "cashierName": "Jane Kasir",
  "cashierUsername": "jane.kasir",
  "cashierRole": "KASIR",
  "openingCash": 100000.0,
  "closingCash": 250000.0,
  "expectedCash": 240000.0,
  "cashDifference": 10000.0,
  "openedAt": "2026-06-16T09:00:00",
  "closedAt": "2026-06-16T17:00:00",
  "status": "CLOSED",
  "notes": "Shift ditutup oleh supervisor"
}
```

### 4.4 Current Shift User Login

```http
GET /api/cashier-shifts/current
Authorization: Bearer <JWT_TOKEN>
```

Jika ada shift aktif:

```json
{
  "id": 12,
  "cashierId": 3,
  "cashierName": "Jane Kasir",
  "cashierUsername": "jane.kasir",
  "cashierRole": "KASIR",
  "openingCash": 100000.0,
  "openedAt": "2026-06-16T09:00:00",
  "closedAt": null,
  "status": "OPEN",
  "notes": "Shift pagi kasir outlet"
}
```

Jika tidak ada shift aktif, gunakan salah satu kontrak berikut dan pertahankan
konsisten:

```http
204 No Content
```

atau:

```http
404 Not Found
```

```json
{
  "success": false,
  "message": "Shift aktif belum dibuka oleh Manajemen."
}
```

Frontend dapat menangani kondisi kosong sebagai "belum aktif".

### 4.5 List Semua Shift

```http
GET /api/cashier-shifts?status=OPEN&role=KASIR&date=2026-06-16
Authorization: Bearer <JWT_TOKEN_MANAGEMENT>
```

Query opsional:

- `status`: `OPEN` atau `CLOSED`
- `role`: `KASIR` atau `GUDANG`
- `date`: format `yyyy-MM-dd`, berdasarkan tanggal `openedAt`

Response:

```json
[
  {
    "id": 12,
    "cashierId": 3,
    "cashierName": "Jane Kasir",
    "cashierUsername": "jane.kasir",
    "cashierRole": "KASIR",
    "openingCash": 100000.0,
    "closingCash": null,
    "expectedCash": null,
    "cashDifference": null,
    "openedAt": "2026-06-16T09:00:00",
    "closedAt": null,
    "status": "OPEN",
    "notes": "Shift pagi kasir outlet"
  }
]
```

## 5. Perubahan Database Yang Disarankan

Tabel `cashier_shifts` perlu menyimpan target user secara eksplisit, bukan
hanya mengambil user dari token yang membuka shift.

Field minimum:

| Field | Tipe | Catatan |
|---|---|---|
| `id` | bigint/uuid | Primary key |
| `user_id` | FK users | Target user shift |
| `opened_by_user_id` | FK users | Management yang membuka |
| `closed_by_user_id` | FK users nullable | Management yang menutup |
| `opening_cash` | decimal | Tidak boleh negatif |
| `closing_cash` | decimal nullable | Diisi saat close |
| `expected_cash` | decimal nullable | Dihitung backend |
| `cash_difference` | decimal nullable | `closing - expected` |
| `status` | enum/string | `OPEN`, `CLOSED` |
| `opened_at` | timestamp | Waktu open |
| `closed_at` | timestamp nullable | Waktu close |
| `notes` | text nullable | Catatan open/close |

Tambahkan unique partial index agar satu user hanya punya satu shift aktif:

```sql
CREATE UNIQUE INDEX uq_cashier_shifts_user_open
ON cashier_shifts(user_id)
WHERE status = 'OPEN';
```

Jika database tidak mendukung partial index, validasi harus dijaga dengan lock
transaksional saat membuka shift.

## 6. POS Checkout

Frontend mengutamakan endpoint canonical:

```http
POST /api/transactions
Authorization: Bearer <JWT_TOKEN_KASIR>
Idempotency-Key: <uuid>
Content-Type: application/json
```

Frontend masih dapat fallback ke:

```http
POST /api/pos/checkout
```

Payload:

```json
{
  "transactionType": "DINE_IN",
  "paymentMethod": "CASH",
  "customerName": "Budi",
  "tableNumber": "12",
  "cashReceived": 50000.0,
  "notes": "Pesanan Meja 12",
  "discountAmount": 5000.0,
  "discountNotes": "Promo Weekend",
  "items": [
    {
      "productId": 1,
      "quantity": 1,
      "notes": "Es batu sedikit"
    }
  ]
}
```

Validasi wajib:

- User role `KASIR` wajib punya shift `OPEN`.
- `items` tidak boleh kosong.
- `productId` wajib aktif.
- `quantity` wajib integer lebih dari `0`.
- Backend menghitung ulang subtotal, pajak, diskon, dan total.
- Untuk `DINE_IN`, `tableNumber` wajib dan harus valid.
- Untuk `CASH`, `cashReceived` wajib lebih besar atau sama dengan total akhir.
- Stok recipe harus cukup.
- Pengurangan stok, transaction, transaction items, kitchen order, status meja,
  dan stock movement harus atomic dalam satu database transaction.

Jika shift belum aktif:

```http
422 Unprocessable Entity
```

```json
{
  "success": false,
  "message": "Shift kasir belum dibuka oleh Manajemen."
}
```

Jika stok tidak cukup:

```http
422 Unprocessable Entity
```

```json
{
  "success": false,
  "message": "Stok tidak cukup untuk bahan: Fresh Milk. Tersedia: 100.0, Dibutuhkan: 150.0"
}
```

Response sukses:

```json
{
  "id": 120,
  "transactionNumber": "TRX-20260616-0120",
  "invoiceNumber": "INV-20260616-0120",
  "subtotal": 25000.0,
  "tax": 2750.0,
  "discountAmount": 5000.0,
  "total": 22750.0,
  "items": [
    {
      "productId": 1,
      "productName": "Latte",
      "quantity": 1,
      "unitPrice": 25000.0,
      "subtotal": 25000.0
    }
  ],
  "transactionDate": "2026-06-16T10:00:00",
  "status": "PAID",
  "transactionType": "DINE_IN",
  "paymentMethod": "CASH",
  "cashierName": "Jane Kasir",
  "customerName": "Budi"
}
```

### Idempotency-Key

Jika header `Idempotency-Key` yang sama dikirim ulang oleh user yang sama,
backend harus mengembalikan transaksi yang sama dan tidak mengurangi stok dua
kali.

## 7. POS Catalog dan Summary

```http
GET /api/pos/catalog?keyword=
```

Response:

```json
{
  "cashierName": "Jane Kasir",
  "taxRate": 0.11,
  "paymentMethods": [
    "CASH",
    "QRIS",
    "CARD"
  ],
  "products": [
    {
      "id": 1,
      "code": "PROD-LATTE",
      "name": "Latte",
      "categoryName": "Coffee",
      "sellingPrice": 25000.0,
      "available": true,
      "maximumOrderQuantity": 10
    }
  ]
}
```

`taxRate` harus rasio. Untuk pajak 11%, kirim `0.11`, bukan `11`.

```http
GET /api/pos/summary
```

Response:

```json
{
  "shiftActive": true,
  "activeShiftId": 12,
  "todaySalesCount": 4,
  "todaySalesAmount": 125000.0,
  "pendingKitchenOrdersCount": 2
}
```

## 8. User Presence

Frontend memakai endpoint ini untuk kontak Gudang online:

```http
GET /api/users/online?role=GUDANG
```

Response harus berupa array user:

```json
[
  {
    "id": 5,
    "fullName": "Budi Gudang",
    "username": "gudang_budi",
    "active": true,
    "phoneNumber": "6281299999999",
    "lastActivity": "2026-06-16T23:10:00",
    "isOnline": true,
    "role": {
      "id": 2,
      "name": "GUDANG",
      "description": "Warehouse"
    }
  }
]
```

User dianggap online jika `lastActivity` berada dalam 5 menit terakhir.

## 9. Stock Request

Endpoint:

```http
POST /api/stock-requests
GET /api/stock-requests?targetRole=MANAGEMENT
PATCH /api/stock-requests/{id}/process
PATCH /api/stock-requests/{id}/complete
PATCH /api/stock-requests/{id}/reject
```

Create payload:

```json
{
  "ingredientId": 1,
  "requestedQuantity": 50.0,
  "notes": "Susu UHT untuk stok espresso bar"
}
```

List response item:

```json
{
  "id": 1,
  "requestNumber": "SR-1781626216812",
  "ingredientId": 1,
  "ingredientCode": "ING-001",
  "ingredientName": "Arabica Bean",
  "ingredientUnit": "gram",
  "requestedQuantity": 50.0,
  "notes": "Susu UHT untuk stok espresso bar",
  "status": "REQUESTED",
  "requestedBy": "gudang_user",
  "requestedByRole": "GUDANG",
  "targetRole": "MANAGEMENT",
  "type": "STOCK_REQUEST",
  "rejectReason": null,
  "requestedAt": "2026-06-16T23:10:15",
  "processedBy": null,
  "processedAt": null,
  "completedAt": null
}
```

Status canonical:

```text
REQUESTED -> PROCESSING -> COMPLETED
          -> REJECTED
```

Jika approval wajib:

```text
PENDING -> APPROVED -> PROCESSING -> COMPLETED
        -> REJECTED
```

`complete` harus atomic:

1. Lock stock request.
2. Validasi status.
3. Update stok bahan.
4. Buat stock movement.
5. Ubah status ke `COMPLETED`.
6. Commit.

## 10. Centralized Approval

Endpoint:

```http
GET  /api/approvals?targetRole=GUDANG
GET  /api/approvals/{id}
POST /api/approvals/{id}/approve
POST /api/approvals/{id}/reject
```

Reject payload:

```json
{
  "reason": "Data supplier belum lengkap"
}
```

Response item:

```json
{
  "id": 1,
  "requestNumber": "APR-VOID-1781626216802",
  "type": "VOID_TRANSACTION",
  "status": "PENDING",
  "requestedByUsername": "admin_user",
  "requestedByName": "Admin POS Test",
  "requestedByRole": "MANAGEMENT",
  "targetRole": "GUDANG",
  "approvedByUsername": null,
  "reason": "Pengajuan void transaksi TRX-1781626216791",
  "rejectReason": null,
  "referenceId": 4,
  "payloadJson": "{}",
  "createdAt": "2026-06-16T23:10:15",
  "requestedAt": "2026-06-16T23:10:15"
}
```

Aturan keamanan:

- User pembuat request tidak boleh approve/reject request sendiri.
- User yang memproses wajib memiliki role sama dengan `targetRole`.
- Pelanggaran mengembalikan `403`.

```json
{
  "success": false,
  "message": "Anda tidak memiliki izin untuk memproses pengajuan ini."
}
```

## 11. Meja dan Kitchen Order

Endpoint meja:

```http
GET    /api/tables
GET    /api/tables/{id}
POST   /api/tables
PUT    /api/tables/{id}
PATCH  /api/tables/{id}/status
DELETE /api/tables/{id}
```

Item response:

```json
{
  "id": 12,
  "number": "12",
  "capacity": 4,
  "location": "Indoor",
  "status": "AVAILABLE"
}
```

Status:

- `AVAILABLE`
- `OCCUPIED`
- `RESERVED`
- `CLEANING`

Saat checkout `DINE_IN` berhasil, backend idealnya mengubah meja menjadi
`OCCUPIED` secara atomic.

Endpoint kitchen:

```http
GET   /api/kitchen/orders?cashier=current
GET   /api/kitchen/orders/{id}
PATCH /api/kitchen/orders/{id}/status
```

Status kitchen yang disarankan:

- `WAITING`
- `PROCESSING`
- `READY`
- `SERVED`
- `CANCELLED`

## 12. Warehouse dan Stock Movement

```http
GET /api/warehouse
GET /api/stock-movements
```

Warehouse response minimum:

```json
{
  "generatedAt": "2026-06-16T23:10:00",
  "totalIngredients": 20,
  "totalStock": 50000.0,
  "lowStockCount": 3,
  "requestApprovalCount": 2,
  "inventory": [],
  "stockMovements": [],
  "currentUser": null
}
```

Stock movement item:

```json
{
  "id": 100,
  "ingredientName": "Fresh Milk",
  "movementType": "SALE_CONSUMPTION",
  "quantity": -150.0,
  "stockBefore": 1000.0,
  "stockAfter": 850.0,
  "referenceNumber": "TRX-20260616-0120",
  "movementDate": "2026-06-16T10:00:00"
}
```

Setiap perubahan stok wajib membuat audit trail stock movement.

## 13. Endpoint Legacy Yang Harus Diputuskan

Endpoint berikut pernah dipanggil atau disebut dalam integrasi. Backend perlu
memilih: dokumentasikan sebagai endpoint resmi, migrasikan frontend ke endpoint
canonical, atau pertahankan alias sementara dengan status deprecated.

| Endpoint | Keputusan disarankan |
|---|---|
| `POST /api/pos/checkout` | Alias sementara ke `POST /api/transactions` |
| `POST /api/ingredients/submit-new` | Tetap sebagai creator approval `NEW_INGREDIENT` |
| `GET /api/approvals/purchase-orders` | Migrasikan ke `/api/approvals` |
| `POST /api/approvals/purchase-orders/{id}/approve` | Migrasikan ke `/api/approvals/{id}/approve` |
| `POST /api/approvals/purchase-orders/{id}/reject` | Migrasikan ke `/api/approvals/{id}/reject` |
| `POST /api/transactions/{id}/void` | Dokumentasikan efek stok dan approval |
| `GET /api/reports/*/csv` | Dokumentasikan content type `text/csv` |

## 14. Acceptance Criteria Backend

### Shift Management

- Login `MANAGEMENT` dapat melihat menu user dan shift.
- `MANAGEMENT` dapat membuka shift untuk user `KASIR`.
- `MANAGEMENT` dapat membuka shift untuk user `GUDANG`.
- `KASIR` dan `GUDANG` mendapat `403` jika mencoba open/close shift sendiri.
- User target tidak bisa punya dua shift `OPEN`.
- `GET /api/cashier-shifts/current` untuk kasir aktif mengembalikan shift
  `OPEN`.
- `GET /api/cashier-shifts/current` untuk kasir belum aktif mengembalikan
  kontrak kosong yang konsisten.
- Close shift menghitung `expectedCash` dan `cashDifference`.

### POS

- Checkout kasir tanpa shift ditolak `422`.
- Checkout kasir dengan shift `OPEN` berhasil.
- Backend menghitung ulang total transaksi.
- Stok recipe berkurang.
- Stock movement tercatat.
- Kitchen order dibuat.
- Meja dine-in berubah menjadi `OCCUPIED`.
- Idempotency key mencegah transaksi ganda.
- Jika satu langkah gagal, seluruh transaksi rollback.

### Stock dan Approval

- Stock request list mengembalikan array langsung.
- Field documented seperti `ingredientUnit`, `requestedByRole`, `targetRole`,
  dan `rejectReason` tersedia.
- Approval list terpusat mendukung `targetRole`.
- Self-processing approval ditolak `403`.
- State conflict mengembalikan `409`.

### Error Handling

- Semua error bisnis punya body JSON dan field `message`.
- Permission error tidak berubah menjadi `500`.
- Validation error tidak berubah menjadi `500`.
- Pesan shift menjelaskan bahwa shift harus dibuka oleh Manajemen.
- Pesan stok menyebut bahan, stok tersedia, dan kebutuhan.

## 15. Checklist Pengujian Integrasi

1. Login sebagai `MANAGEMENT`.
2. Ambil `GET /api/users`.
3. Ambil `GET /api/cashier-shifts`.
4. Buka shift untuk user `KASIR`.
5. Login sebagai `KASIR`.
6. Ambil `GET /api/cashier-shifts/current`.
7. Ambil `GET /api/pos/catalog`.
8. Checkout `CASH` dine-in via `POST /api/transactions`.
9. Ulangi checkout dengan `Idempotency-Key` yang sama.
10. Pastikan transaksi tidak terduplikasi.
11. Login kembali sebagai `MANAGEMENT`.
12. Tutup shift kasir.
13. Login sebagai `KASIR` dan pastikan checkout berikutnya ditolak `422`.
14. Buka shift untuk user `GUDANG`.
15. Pastikan user `GUDANG` dapat melihat status shift aktifnya sendiri.
16. Buat stock request.
17. Process dan complete stock request.
18. Pastikan stok dan stock movement berubah satu kali.
19. Coba approve request sendiri.
20. Pastikan backend mengembalikan `403`.

## 16. Catatan Integrasi Frontend

Frontend saat ini:

- Mengirim JWT Bearer melalui shared `NetworkClient`.
- Memprioritaskan error field `message`, lalu `error`, lalu validation
  `errors`.
- Mengharapkan array langsung untuk endpoint list.
- Mengirim checkout ke `POST /api/transactions` lebih dulu, lalu fallback ke
  `/api/pos/checkout` jika endpoint utama tidak tersedia.
- Mengirim `Idempotency-Key` saat checkout.
- Mengirim `items`, bukan `transactionItems`.
- Mengirim nilai uang dan quantity sebagai JSON number.
- Memblokir tombol pembayaran jika shift tidak `OPEN`.
- Tidak menyediakan tombol open/close shift di role `KASIR` atau `GUDANG`.
- Menyediakan open/close shift hanya di menu `MANAGEMENT`.

Jika backend mengubah wrapper response, nama field, status, atau payload,
perubahan tersebut harus didokumentasikan agar model Swift dapat disesuaikan.
