# BrewLedger macOS

BrewLedger adalah aplikasi desktop macOS native untuk operasional cafe atau
restoran: POS kasir, manajemen shift, stok gudang, approval, transaksi, meja,
laporan, audit log, dan manajemen user. Aplikasi ini dibangun dengan SwiftUI,
MVVM, dan REST API client berbasis `async/await` untuk terhubung ke backend
BrewLedger.

## Ringkasan Teknis

| Area | Detail |
|---|---|
| Platform | macOS native app |
| UI | SwiftUI, `NavigationSplitView`, reusable theme/components |
| Arsitektur | MVVM + service layer |
| Networking | `URLSession`, `async/await`, JSON REST API |
| Auth | JWT Bearer token, disimpan di macOS Keychain |
| Session | `SessionManager` + `NotificationCenter` untuk sesi kedaluwarsa |
| Backend default | `http://localhost:8081` |
| Scheme Xcode | `BrewLedger` |
| Test target | `BrewLedgerTests`, `BrewLedgerUITests` |

## Fitur Utama

- Login JWT dan restore session otomatis dari Keychain.
- Sidebar berbasis role untuk `MANAGEMENT`, `KASIR`, `GUDANG`, dan `ADMIN`.
- Dashboard operasional dan dashboard gudang.
- POS/catalog kasir dengan cart, validasi shift aktif, validasi stok, checkout,
  dan dukungan idempotency key.
- Manajemen shift oleh role management.
- Produk, recipe, HPP, kategori, bahan baku, supplier, dan warehouse stock.
- Pengajuan update stok dan approval workflow.
- Purchase order, transaksi, table management, kitchen order, reports, CSV
  export, activity log, dan user management.
- Heartbeat endpoint untuk menjaga status user/session tetap sinkron.

## Struktur Project

```text
BrewLedger/
  BrewLedgerApp.swift              # App entry point dan session routing
  ContentView.swift                # Shell utama setelah login
  Core/
    Config/AppConfig.swift         # Konfigurasi legacy/pendamping
    Storage/TokenManager.swift     # Penyimpanan JWT di Keychain
  Models/                          # DTO request/response API
  Services/                        # REST service per domain
  Utilities/Constants.swift        # Base URL aktif untuk NetworkClient
  ViewModels/                      # State, business flow, dan binding UI
  Views/                           # SwiftUI screens per modul
BrewLedgerTests/                   # Unit tests dengan Swift Testing
BrewLedgerUITests/                 # XCTest UI launch/performance tests
docs/                              # Audit dan roadmap teknis
dist/                              # Artefak distribusi lokal, tidak wajib commit
```

## Prasyarat

- macOS dengan Xcode yang mendukung target macOS project ini.
- Backend BrewLedger berjalan lokal atau remote.
- Akses GitHub untuk push ke remote.

Target deployment saat audit ini terbaca sebagai `MACOSX_DEPLOYMENT_TARGET =
26.0` di project Xcode. Jika ingin menjalankan di macOS yang lebih lama,
sesuaikan deployment target melalui Xcode project settings.

## Setup Lokal

1. Clone repo:

   ```bash
   git clone https://github.com/Bapakardhie93/BrewLedger-macos.git
   cd BrewLedger-macos
   ```

2. Buka project:

   ```bash
   open BrewLedger.xcodeproj
   ```

3. Pastikan backend aktif di port yang sesuai.

   Base URL yang dipakai request API ada di:

   ```swift
   // BrewLedger/Utilities/Constants.swift
   static let baseURL = "http://localhost:8081"
   ```

4. Jalankan app dari Xcode dengan scheme `BrewLedger`.

## Konfigurasi Backend

`NetworkClient` menggunakan `Constants.baseURL`, bukan `AppConfig.baseURL`.
Saat audit, keduanya mengarah ke host lokal port `8081`, tetapi sumber aktifnya
tetap `BrewLedger/Utilities/Constants.swift`.

Semua endpoint selain login mengirim header:

```http
Authorization: Bearer <jwt-token>
Accept: application/json
Content-Type: application/json
```

Token JWT disimpan menggunakan `TokenManager` di Keychain, dengan fallback
migrasi dari `UserDefaults` key lama `jwt_token`.

## Role dan Navigasi

Role dinormalisasi dengan menghapus prefix `ROLE_` dan memakai uppercase.
Mapping navigasi berada di `BrewLedger/Models/SidebarDestination.swift`.

| Role | Menu utama |
|---|---|
| `KASIR` | Produk/POS, Manajemen Meja, Pengaturan |
| `GUDANG` | Dashboard Gudang, Bahan Baku, Riwayat Stok, Pengajuan Update Stok, Persetujuan |
| `MANAGEMENT` | Dashboard, Produk, Bahan Baku, Supplier, Persetujuan, Manajemen Shift, Monitor Orderan, Manajemen Meja, Laporan, Log Audit, Manajemen User, Pengaturan |
| `ADMIN` | Semua menu kecuali Manajemen User |

## Endpoint Backend yang Dipakai

Endpoint utama yang dipanggil service layer:

| Domain | Endpoint |
|---|---|
| Auth | `POST /api/auth/login`, `GET /api/auth/me` |
| Heartbeat | `POST /api/users/heartbeat` |
| Dashboard | `GET /api/dashboard` |
| Users | `GET/POST /api/users`, `GET/PUT/DELETE /api/users/{id}`, `POST /api/users/{id}/activate`, `POST /api/users/{id}/deactivate` |
| Products | `GET/POST /api/products`, `PUT /api/products/{id}` |
| POS | `GET /api/pos/catalog`, `POST /api/transactions`, `POST /api/pos/checkout`, `GET /api/cashier-shifts/current` |
| Shifts | `GET /api/cashier-shifts`, `POST /api/cashier-shifts/open?userId={id}`, `POST /api/cashier-shifts/{id}/close` |
| Ingredients | `GET/POST /api/ingredients`, `POST /api/ingredients/submit-new`, `PUT /api/ingredients/{id}` |
| Suppliers | `GET/POST /api/suppliers`, `PUT/DELETE /api/suppliers/{id}` |
| Warehouse | `GET /api/warehouse`, `GET /api/stock-movements`, `GET/POST /api/stock-requests` |
| Approvals | `GET /api/approvals`, `GET /api/approvals/{id}`, `POST /api/approvals/{id}/approve`, `POST /api/approvals/{id}/reject` |
| Purchase Orders | `GET /api/purchase-orders` |
| Transactions | `GET /api/transactions`, `GET /api/transactions/{id}`, `POST /api/transactions/{id}/void` |
| Tables | `GET/POST /api/tables`, `PUT/DELETE /api/tables/{id}`, `POST /api/tables/{id}/status` |
| Kitchen | `GET /api/kitchen/orders`, `POST /api/kitchen/orders/{id}/status` |
| Reports | `GET /api/reports/sales`, `GET /api/reports/purchases`, `GET /api/reports/inventory`, dan endpoint CSV terkait |
| Activity Logs | `GET /api/activity-logs` |

Kontrak backend yang lebih detail ada di
`docs/BACKEND_FIX_GUIDE.md` dan `docs/BACKEND_DEVELOPMENT_ROADMAP.md`.

## Build dan Test

Lihat target dan scheme:

```bash
xcodebuild -list -project BrewLedger.xcodeproj
```

Jalankan test macOS:

```bash
xcodebuild test \
  -project BrewLedger.xcodeproj \
  -scheme BrewLedger \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/BrewLedgerDerivedData
```

Catatan: pada environment sandbox, `xcodebuild` dapat memunculkan warning
CoreSimulator atau permission DerivedData. Gunakan `-derivedDataPath` ke folder
sementara untuk menghindari konflik permission lokal.

## Distribusi

Repo ini memiliki artefak DMG lokal di `dist/`. Artefak distribusi sebaiknya
dibuat dari build release yang bersih dan dipublikasikan via GitHub Release,
bukan dijadikan sumber utama dokumentasi.

Checklist release manual:

1. Pastikan backend target sudah benar.
2. Jalankan unit test dan smoke test login/POS.
3. Build `Release` dari Xcode.
4. Buat DMG/notarization sesuai kebutuhan distribusi internal.
5. Tag versi dan publish release notes.

## Dokumentasi Lanjutan

- `docs/TECHNICAL_AUDIT.md`: hasil audit repo macOS saat ini.
- `docs/BACKEND_FIX_GUIDE.md`: kontrak dan perbaikan backend prioritas.
- `docs/BACKEND_DEVELOPMENT_ROADMAP.md`: roadmap backend.
- `docs/FRONTEND_DEVELOPMENT_ROADMAP.md`: roadmap frontend.

## Catatan Audit Singkat

- Arsitektur MVVM sudah konsisten: View memanggil ViewModel, ViewModel
  memanggil Service, Service memanggil `NetworkClient`.
- Error handling API sudah cukup matang untuk status `400`, `401`, `403`,
  `404`, `409`, `422`, dan `5xx`.
- `TokenManager` sudah memakai Keychain, lebih aman daripada menyimpan JWT di
  `UserDefaults`.
- Ada duplikasi konfigurasi base URL antara `AppConfig` dan `Constants`; yang
  aktif adalah `Constants`.
- Unit test sudah mencakup RBAC, DTO backend, stock request, approval, shift,
  dan POS guardrail.
