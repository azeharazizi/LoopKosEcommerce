# LoopKos Flutter

**LoopKos** adalah aplikasi mobile marketplace ekonomi sirkular khusus barang kos mahasiswa berbasis **Flutter** dan **Supabase**. Aplikasi ini membantu mahasiswa menjual kembali perabot, elektronik, peralatan dapur, buku, dan perlengkapan kos — baik satuan maupun dalam bentuk paket *bundle* siap huni — secara aman dan praktis di lingkungan kampus.

---

## Fitur Utama

- **Splash & Autentikasi (`SplashScreen`, `LoginScreen`)**: Masuk dan daftar akun mahasiswa dengan validasi form, pilihan kampus, serta manajemen sesi berbasis Supabase Auth.
- **Beranda & Katalog (`HomeScreen`)**: Pencarian produk, filter 6 kategori (*Furnitur & Kamar*, *Elektronik & Gadget*, *Dapur & Makan*, *Pakaian & Fashion*, *Buku & Alat Tulis*, *Lainnya*), serta *fallback* data katalog offline.
- **Paket Bundle (`BundleScreen`)**: Penawaran paket perabot kos hemat lengkap dengan rincian isi barang dan perhitungan diskon.
- **Detail Produk & Keranjang (`ProductDetailScreen`, `CartProvider`)**: Galeri foto barang, info penjual & kampus, kontak WhatsApp penjual, serta proteksi keranjang satu penjual (*single-seller cart guard*).
- **Checkout & Pembayaran (`CheckoutScreen`, `PaymentDetailsScreen`, `TransactionsScreen`)**: Pemilihan metode serah terima (*pickup* / kurir), ringkasan total biaya, instruksi transfer, dan pelacakan status transaksi pembeli maupun penjual.
- **Jual Barang & Daftar Iklan (`SellRoomScreen`, `MyListingsScreen`)**: Wizard 3 langkah untuk menjual barang satuan atau membuat paket *bundle*, unggah foto, dan pengelolaan daftar iklan aktif.
- **Profil & Dampak Sirkular (`ProfileScreen`)**: Edit profil & rekening bank penjual, serta ringkasan estimasi pengurangan limbah dan emisi CO2 dari transaksi preloved.

---

## Tech Stack

- **Framework**: Flutter (Material 3, Dark Midnight Navy theme)
- **State Management**: `provider`
- **Backend & Auth**: `supabase_flutter` + REST API (`http`)
- **UI & Utilitas**: `google_fonts`, `image_picker`, `url_launcher`, `intl`
- **CI**: GitHub Actions (`flutter analyze` & `flutter test`)

---

## Struktur Proyek

```text
lib/
├── core/          # Konstanta aplikasi (kategori, kampus, bank, formatter) & tema warna
├── models/        # Model data (AuthUser, CartItem, ReviewModel) & MockData offline
├── providers/     # AuthProvider & CartProvider (ChangeNotifier)
├── screens/       # 11 halaman utama aplikasi LoopKos
├── services/      # ApiService (REST client ke Supabase Edge Function)
├── widgets/       # Komponen UI bersama (AppBackground, LoopKosHeader, MainShell, UI Kit)
└── main.dart      # Entry point, MultiProvider, routing, dan AuthGate
test/              # Unit & widget test suite
```

---

## Anggota Kelompok

| No | Nama Lengkap | GitHub |
|---|---|---|
| 1 | Narendra Prima Putra Mandira | [@merzxnrn](https://github.com/merzxnrn) |
| 2 | Azhar Azizi | [@azeharazizi](https://github.com/azeharazizi) |
| 3 | Mario Bimawan | [@mariobimawansetyo-hue](https://github.com/mariobimawansetyo-hue) |
| 4 | Suci Nur Aisyah | [@cicithekid](https://github.com/cicithekid) |
| 5 | Benedicta Chika | [@chikaciku](https://github.com/chikaciku) |
| 6 | Aliyah Putri Ananta | [@aliyannt](https://github.com/aliyannt) |
| 7 | Sheva Fairuz Rafid Rifa'i | [@fairuz789](https://github.com/fairuz789) |

---

## Cara Menjalankan Proyek

### Prasyarat
- Flutter SDK (channel `stable`, Dart SDK `^3.13.7`)
- Android Studio / VS Code dengan ekstensi Flutter & Dart

### Instalasi & Menjalankan
```bash
git clone https://github.com/merzxnrn/LoopKos-Flutter.git
cd LoopKos-Flutter
flutter pub get
flutter run
```

### Analisis Kode & Pengujian
```bash
flutter analyze
flutter test
```
