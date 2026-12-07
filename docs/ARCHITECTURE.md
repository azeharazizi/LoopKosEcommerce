# Arsitektur Aplikasi LoopKos Flutter

## 1. Struktur Folder `lib/`

- `core/`: Konstanta aplikasi (`constants.dart`) dan konfigurasi tema gelap (`theme.dart`).
- `models/`: Model data (`AuthUser`, `CartItem`, `ReviewModel`) dan data katalog offline (`mock_data.dart`).
- `providers/`: State management berbasis `ChangeNotifier` (`AuthProvider`, `CartProvider`).
- `screens/`: 11 halaman utama aplikasi mulai dari `SplashScreen` hingga `ProfileScreen`.
- `services/`: Client REST API (`ApiService`) dengan timeout dan parsing error aman.
- `widgets/`: Komponen UI bersama (`AppBackground`, `LoopKosHeader`, `MainShell`, `ui_kit.dart`).

## 2. State Management & Routing

- `AuthProvider`: Mengelola sesi Supabase Auth, profil pengguna, login, register, dan logout.
- `CartProvider`: Mengelola daftar keranjang, total harga diskon, serta *single-seller guard*.
- Routing utama didefinisikan di `lib/main.dart` melalui `AuthGate` dan `onGenerateRoute`.

## 3. Ringkasan Endpoint `ApiService`

- Auth & Profil: `POST /auth/register`, `GET /profile`, `PUT /profile`
- Produk: `GET /products`, `GET /products/:id`, `POST /products`, `DELETE /products/:id`
- Bundle: `GET /bundles`, `POST /bundles`
- Transaksi & Upload: `GET /transactions`, `POST /transactions`, `PUT /transactions/:id`, `POST /upload`

## 4. Pengujian (`test/`)

- `test/constants_test.dart`: Unit test untuk `AppConstants.formatRp`, `AppConstants.formatPhoneForWa`, `AppConstants.categoryIconData`, serta validasi `campusOptions`, `bankOptions`, dan `conditions`.
