# Alur Checkout, Pembayaran, & Checklist QA

## 1. Alur Checkout & Transaksi

1. **Checkout (CheckoutScreen):** Validasi sesi login, keranjang tidak kosong, single-seller, serta metode serah terima (*pickup* gratis atau kurir dengan biaya Rp15.000).

2. **Pembayaran (PaymentDetailsScreen):** Menampilkan rincian total bayar, rekening penjual, dan unggah/konfirmasi pembayaran.

3. **Riwayat (TransactionsScreen):** Menampilkan status transaksi baik sebagai pembeli maupun penjual.

## 2. Checklist QA 11 Layar Utama

| No | Layar | Skenario Uji Utama | Status |
|---|---|---|---|
| 1 | SplashScreen | Logo & wordmark tampil rapi tanpa overflow | Lulus |
| 2 | LoginScreen | Validasi email/password, pindah tab Masuk & Daftar | Lulus |
| 3 | HomeScreen | Pencarian, filter 6 kategori, reset filter | Lulus |
| 4 | BundleScreen | Tambah ke keranjang, beli langsung, guard penjual berbeda | Lulus |
| 5 | ProductDetailScreen | Info barang, harga, tombol WhatsApp & keranjang | Lulus |
| 6 | CheckoutScreen | Pilih pickup/kurir, validasi alamat, hitung total | Lulus |
| 7 | PaymentDetailsScreen | Detail tagihan & navigasi kembali ke tab utama | Lulus |
| 8 | TransactionsScreen | Daftar pesanan pembeli & penjual | Lulus |
| 9 | SellRoomScreen | Wizard 3 langkah jual satuan & bundle, clamp diskon | Lulus |
| 10 | MyListingsScreen | Daftar iklan aktif & hapus produk | Lulus |
| 11 | ProfileScreen | Edit profil, info dampak sirkular, konfirmasi logout | Lulus |