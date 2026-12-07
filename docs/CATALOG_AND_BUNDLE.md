# Dokumentasi Fitur Katalog & Paket Bundle

## 1. Beranda & Katalog (`HomeScreen`)

- Mendukung pencarian kata kunci produk serta filter 6 kategori (furnitur, elektronik, dapur, pakaian, buku, lainnya).
- Apabila koneksi backend gagal, aplikasi otomatis menggunakan data fallback dari `MockData.products`.
- Tersedia tombol **Reset Filter** saat hasil pencarian kosong.

## 2. Detail Produk (`ProductDetailScreen`)

- Menampilkan galeri foto, kondisi barang, lokasi kos, informasi penjual & kampus, serta ulasan.
- Menyediakan tombol hubungi penjual via WhatsApp (`AppConstants.formatPhoneForWa`) dan tambah ke keranjang.

## 3. Paket Bundle (`BundleScreen`)

- Menampilkan paket hemat barang kos lengkap dengan daftar isi item, harga total, dan potongan diskon.
- Dilengkapi proteksi satu penjual (*single-seller guard*) agar keranjang tidak mencampur barang dari penjual berbeda.
