# Design System & Panduan Pengguna LoopKos

## 1. Palet Warna (Midnight Navy)

Palet warna LoopKos menggunakan tema Midnight Navy dengan latar belakang gelap dan aksen biru untuk menciptakan tampilan aplikasi yang konsisten.

| Token | Kode Hex | Fungsi |
|---|---|---|
| `AppColors.background` | `#060B14` | Latar utama aplikasi |
| `AppColors.card` | `#0E1729` | Permukaan kartu dan modal |
| `AppColors.primary` | `#2563EB` | Tombol CTA utama |
| `AppColors.primaryText` | `#60A5FA` | Aksen teks dan fokus input |
| `AppColors.priceGreen` | `#34D399` | Highlight harga produk |
| `AppColors.destructive` | `#EF4444` | Peringatan dan aksi hapus/logout |

## 2. Tipografi & Komponen Bersama

### Tipografi
LoopKos menggunakan Google Fonts Outfit sebagai font utama aplikasi. Penerapan tipografi dilakukan melalui `AppTheme.darkTheme()` untuk menjaga konsistensi tampilan teks di seluruh halaman.

### Komponen UI
Komponen UI bersama didefinisikan dalam `lib/widgets/ui_kit.dart`, meliputi:

- **ShimmerBox:** Komponen animasi loading sebagai placeholder saat data sedang dimuat.
- **ErrorStateView:** Komponen untuk menampilkan kondisi ketika terjadi kesalahan atau kegagalan pemuatan data.
- **EmptyStateView:** Komponen untuk menampilkan kondisi ketika belum terdapat data yang tersedia.
- **MainShell:** Struktur utama aplikasi yang menyediakan header dan navigasi bawah untuk berpindah antarhalaman.

## 3. Panduan Singkat Pengguna

1. **Registrasi Akun:** Daftar menggunakan nama, email, kampus, dan nomor WhatsApp yang aktif.
2. **Jelajahi Barang:** Cari dan jelajahi barang kebutuhan kos melalui halaman Beranda atau pilih paket hemat pada tab Bundle.
3. **Pembelian Barang:** Masukkan barang ke keranjang, pilih metode serah terima melalui Checkout, lalu pantau status pembelian pada tab Transaksi.
4. **Menjual Barang:** Gunakan tab Jual (`SellRoom`) untuk mengunggah barang yang ingin dijual dan kelola iklan aktif melalui menu Iklan.