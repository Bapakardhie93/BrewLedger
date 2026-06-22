# BrewLedger macOS Technical Audit

Audit date: 2026-06-22

Dokumen ini merangkum kondisi teknis repo BrewLedger macOS berdasarkan source
code yang ada saat audit. Fokusnya adalah membantu maintainer memahami
arsitektur, kontrak backend, area stabil, risiko, dan prioritas pengembangan.

## 1. Executive Summary

BrewLedger macOS adalah client SwiftUI native dengan struktur MVVM yang cukup
rapi. Layering utama sudah jelas:

```text
Views -> ViewModels -> Services -> NetworkClient -> Backend REST API
```

State autentikasi ditangani oleh `SessionManager`, JWT disimpan di Keychain
melalui `TokenManager`, dan semua request backend dikonsolidasikan lewat
`NetworkClient`. Navigasi berbasis role berada di `SidebarDestination`, sehingga
akses UI dapat diaudit dari satu tempat.

Area yang sudah kuat:

- Pemisahan View, ViewModel, Model, Service, dan Core cukup konsisten.
- Error API sudah dipetakan ke pesan user-facing yang masuk akal.
- RBAC di UI sudah memiliki unit test.
- DTO backend untuk POS, stock request, approval, product, dan shift sudah
  dilindungi test decoding/encoding.
- POS memiliki guardrail untuk shift aktif dan stok maksimum.

Area yang perlu dibereskan:

- Konfigurasi base URL masih dobel: `Constants.baseURL` dan
  `AppConfig.baseURL`.
- Backend contract masih perlu distabilkan, terutama shift management,
  checkout atomic, approval, stock movement, dan error format.
- Build/test command perlu dijalankan di environment Xcode normal karena
  sandbox dapat mengganggu CoreSimulator/DerivedData.
- `dist/` berisi artefak DMG lokal; sebaiknya diperlakukan sebagai release
  artifact, bukan source artifact.

## 2. Project Inventory

| Path | Peran |
|---|---|
| `BrewLedger/BrewLedgerApp.swift` | Entry point app, memilih `LoginView` atau `ContentView` berdasarkan session |
| `BrewLedger/ContentView.swift` | Shell utama, sidebar, role navigation, account menu |
| `BrewLedger/Core/Storage/TokenManager.swift` | JWT storage di Keychain |
| `BrewLedger/Services/NetworkClient.swift` | HTTP client terpusat, auth header, error mapping |
| `BrewLedger/Services/*.swift` | Service per domain API |
| `BrewLedger/ViewModels/*.swift` | State dan business flow untuk screen |
| `BrewLedger/Models/*.swift` | DTO API dan domain model client |
| `BrewLedger/Views/**/*.swift` | SwiftUI views per modul |
| `BrewLedgerTests/BrewLedgerTests.swift` | Unit tests berbasis Swift Testing |
| `BrewLedgerUITests/` | UI/performance launch test |
| `docs/` | Roadmap, backend guide, dan audit |

## 3. Architecture

### App Lifecycle

`BrewLedgerApp` membuat dua shared state object:

- `SessionManager`: login state, role, restore session, logout.
- `HeartbeatViewModel`: menjalankan heartbeat saat user login.

Routing awal:

```text
session.isLoggedIn == true  -> ContentView
session.isLoggedIn == false -> LoginView
```

### Session dan Auth

Login memanggil:

```http
POST /api/auth/login
```

Setelah sukses:

- Token disimpan ke Keychain.
- Role disimpan ke `UserDefaults` key `user_role`.
- Username/profile data disimpan di `UserDefaults` oleh flow login/profile.

Jika API mengembalikan `401` untuk request authenticated,
`NetworkClient` mengirim notification `BrewLedger.sessionExpired`, lalu
`SessionManager` melakukan logout.

### Networking

`NetworkClient` menyediakan:

- `request<T: Decodable>`
- `requestOptional<T: Decodable>`
- `requestVoid`
- `requestText`

Behavior penting:

- Base URL aktif: `Constants.baseURL`.
- Timeout: 30 detik.
- `Accept: application/json` selalu dikirim.
- `Content-Type: application/json` dikirim jika body ada.
- `Authorization: Bearer <token>` dikirim saat `requiresAuth = true`.
- Error body backend dibaca dari `message`, `error`, atau `errors`.

## 4. RBAC dan Navigation

RBAC UI berada di `SidebarDestination.isAvailable(for:)`.
Role dinormalisasi dengan:

```swift
role.replacingOccurrences(of: "ROLE_", with: "").uppercased()
```

Mapping saat audit:

| Role | Akses |
|---|---|
| `KASIR` | Products/POS, Tables, Settings |
| `GUDANG` | Dashboard Gudang, Ingredients, Stock Movements, Stock Requests, Purchase Orders |
| `MANAGEMENT` | Dashboard, Products, Ingredients, Suppliers, Approvals, Shift Management, Transactions, Tables, Reports, Activity Logs, Users, Settings |
| `ADMIN` | Semua kecuali Users |

Catatan audit: `ADMIN` dikecualikan dari `users`. Jika admin seharusnya bisa
kelola user, rule ini perlu disesuaikan bersama backend permission.

## 5. Backend Contract Surface

Service layer saat ini memanggil domain endpoint berikut:

- Auth: `/api/auth/login`, `/api/auth/me`
- Heartbeat: `/api/users/heartbeat`
- Dashboard: `/api/dashboard`
- Users: `/api/users`, `/api/users/{id}`, activate/deactivate
- Product/category: `/api/products`, `/api/categories`
- POS: `/api/pos/catalog`, `/api/transactions`, `/api/pos/checkout`
- Cashier shift: `/api/cashier-shifts`, `/api/cashier-shifts/current`
- Ingredients: `/api/ingredients`, `/api/ingredients/submit-new`
- Suppliers: `/api/suppliers`
- Warehouse: `/api/warehouse`, `/api/stock-movements`
- Stock requests: `/api/stock-requests`, process/complete/reject
- Approvals: `/api/approvals`, approve/reject
- Purchase orders: `/api/purchase-orders`
- Transactions: `/api/transactions`, void
- Tables: `/api/tables`, status update
- Kitchen: `/api/kitchen/orders`, status update
- Reports: `/api/reports/*` and CSV endpoints
- Activity logs: `/api/activity-logs`

Backend perlu mempertahankan status code bisnis yang konsisten:

| Status | Makna |
|---|---|
| `400` | Payload/query invalid |
| `401` | Token hilang/kedaluwarsa/tidak valid |
| `403` | Role tidak punya izin |
| `404` | Resource tidak ditemukan |
| `409` | Konflik state |
| `422` | Validasi bisnis gagal |
| `500...599` | Error server tidak terduga |

## 6. Testing Coverage

Unit test yang ada mencakup:

- RBAC sidebar untuk `KASIR`, `GUDANG`, `MANAGEMENT`, dan `ADMIN`.
- Mapping stock update request ke backend request.
- Decoding stock request backend shape.
- Encoding open cashier shift request.
- Encoding reject approval reason.
- Decoding approval payload bahan baru.
- Decoding product recipe response.
- POS cart limit sesuai stok backend.
- POS checkout guard berdasarkan shift aktif.

UI test masih berupa launch/performance test standar.

Rekomendasi tambahan:

- Test `NetworkClient` dengan `URLProtocol` mock untuk error body dan `401`.
- Test `SessionManager` restore/migrate/logout dengan fake token store.
- Test ViewModel untuk checkout success/failure dan stock request lifecycle.
- Snapshot/UI test ringan untuk role navigation jika project mulai stabil.

## 7. Build Verification Notes

Command inventory:

```bash
xcodebuild -list -project BrewLedger.xcodeproj
```

Target terbaca:

- `BrewLedger`
- `BrewLedgerTests`
- `BrewLedgerUITests`

Scheme terbaca:

- `BrewLedger`

Command test yang disarankan:

```bash
xcodebuild test \
  -project BrewLedger.xcodeproj \
  -scheme BrewLedger \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/BrewLedgerDerivedData
```

Saat audit, environment sandbox menampilkan warning permission dan
CoreSimulator, tetapi project metadata tetap terbaca. Jalankan test final di
Xcode lokal atau terminal dengan akses DerivedData normal.

## 8. Risks and Recommendations

### P0

- Satukan konfigurasi base URL. Pilih `Constants` atau `AppConfig`, lalu hapus
  atau redirect yang tidak aktif.
- Stabilkan backend shift management: hanya `MANAGEMENT` yang membuka/menutup
  shift target user, checkout wajib shift `OPEN`.
- Pastikan checkout backend atomic dan mendukung `Idempotency-Key`.
- Samakan error response backend agar frontend tidak menerima `500` untuk
  validasi bisnis biasa.

### P1

- Tambahkan integration test/mock service untuk checkout, approvals, dan stock
  request.
- Tambahkan audit trail backend untuk shift, stock movement, PO, void, dan user
  management.
- Perjelas strategi release artifact: DMG di GitHub Release, bukan commit biasa.
- Review deployment target macOS `26.0`; turunkan jika aplikasi perlu berjalan
  di macOS release yang lebih luas.

### P2

- Tambahkan environment switching untuk local/staging/production.
- Pertimbangkan SSE/WebSocket untuk pending approval, kitchen order, dan low
  stock notification.
- Tambahkan observability di backend agar error bisnis bisa dilacak per request.

## 9. Documentation Map

- `README.md`: onboarding teknis dan cara menjalankan app.
- `docs/TECHNICAL_AUDIT.md`: audit repo macOS.
- `docs/BACKEND_FIX_GUIDE.md`: kontrak backend prioritas.
- `docs/BACKEND_DEVELOPMENT_ROADMAP.md`: roadmap backend jangka menengah.
- `docs/FRONTEND_DEVELOPMENT_ROADMAP.md`: roadmap frontend.
