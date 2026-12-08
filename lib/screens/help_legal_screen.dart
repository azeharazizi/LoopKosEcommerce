import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../widgets/app_background.dart';
import '../widgets/loopkos_header.dart';
import '../widgets/ui_kit.dart';

class HelpLegalScreen extends StatelessWidget {
  const HelpLegalScreen({super.key});

  static const _faqs = [
    (
      q: 'Bagaimana cara membeli barang atau paket Bundle di LoopKos?',
      a: 'Cari barang di Beranda atau buka tab Bundle Hemat, tambahkan ke Keranjang, atur jumlah (qty), pilih metode pengiriman (Pickup gratis atau Kurir ber-resi), masukkan kode voucher (mis. IGLOOP10), lalu bayar via Payment Gateway Sandbox, E-Wallet, COD, atau Transfer Manual.',
    ),
    (
      q: 'Apakah transaksi di LoopKos aman?',
      a: 'Ya. Platform berjalan di atas koneksi terenkripsi HTTPS/SSL, dilengkapi verifikasi penjual sekampus, pelacakan status & nomor resi, serta mekanisme pengajuan retur apabila barang tidak sesuai deskripsi.',
    ),
    (
      q: 'Bagaimana cara menggunakan kode voucher promo?',
      a: 'Di halaman Checkout, ketik kode voucher seperti IGLOOP10 (diskon Rp 10.000), MABA2026 (diskon 10% maks. Rp 25.000), atau HEMATKOS (diskon Rp 20.000 min. Rp 150.000), lalu tekan Pakai.',
    ),
    (
      q: 'Bagaimana prosedur pengajuan retur barang?',
      a: 'Buka menu Transaksi → tab Pembelian Saya → pilih pesanan berstatus Selesai → tekan Ajukan Retur dalam 2×24 jam setelah barang diterima. Tim Admin akan meninjau dalam 1×24 jam.',
    ),
    (
      q: 'Bagaimana LoopKos menghitung dampak lingkungan (CO₂ & sampah)?',
      a: 'Setiap barang kos preloved yang digunakan kembali diestimasi mencegah rata-rata ~3,2 kg limbah padat dan menghemat ~1,8 kg emisi CO₂ dibandingkan produksi barang baru.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const LoopKosHeader(
          currentRoute: '/help',
          title: 'Bantuan, FAQ & Legal',
          showBack: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: ResponsiveContainer(
            maxWidth: 860,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Customer Support Card
              AppCard(
                color: AppColors.isLight
                    ? const Color(0xFFEFF6FF)
                    : const Color(0xFF0E1B33),
                borderColor: AppColors.primaryBright.withValues(alpha: 0.45),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.support_agent_rounded,
                          color: AppColors.primaryText,
                          size: 22,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Layanan Pelanggan LoopKos',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Butuh bantuan soal pesanan, pembayaran, atau retur? Tim CS kami siap membantu mahasiswa setiap hari pukul 08.00–21.00 WIB.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final msg = Uri.encodeComponent(
                            'Halo CS LoopKos, saya butuh bantuan terkait platform LoopKos.',
                          );
                          launchExternalUri(
                            context,
                            Uri.parse('https://wa.me/6281234567890?text=$msg'),
                            external: true,
                            failureMessage: 'Tidak dapat membuka WhatsApp.',
                          );
                        },
                        icon: const Icon(Icons.chat_outlined, size: 18),
                        label: const Text('Chat CS via WhatsApp'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.whatsapp,
                          foregroundColor: AppColors.background,
                          minimumSize: const Size(48, 46),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // FAQ Section
              Text(
                'PERTANYAAN UMUM (FAQ)',
                style: TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < _faqs.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          iconColor: AppColors.primaryText,
                          collapsedIconColor: AppColors.mutedForeground,
                          title: Text(
                            _faqs[i].q,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          children: [
                            Text(
                              _faqs[i].a,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Legal & Policies (UU PDP, Return Policy, T&C)
              Text(
                'KEAMANAN & LEGALITAS PLATFORM',
                style: TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 10),
              _policyCard(
                icon: Icons.assignment_return_outlined,
                title: 'Kebijakan Retur & Pengembalian Dana',
                color: AppColors.warning,
                body:
                    '1. Pembeli dapat mengajukan retur maksimal 2×24 jam setelah status pesanan selesai apabila barang rusak, tidak lengkap, atau tidak sesuai deskripsi/foto.\n'
                    '2. Pengajuan retur diproses melalui menu Transaksi → Ajukan Retur dan diverifikasi oleh Panel Admin LoopKos maksimal 1×24 jam.\n'
                    '3. Jika disetujui, dana akan dikembalikan ke metode pembayaran awal atau dilakukan penukaran langsung dengan penjual sekampus.',
              ),
              const SizedBox(height: 12),
              _policyCard(
                icon: Icons.shield_outlined,
                title: 'Kebijakan Privasi (Kepatuhan UU PDP No. 27/2022)',
                color: AppColors.priceGreen,
                body:
                    '1. LoopKos menerapkan prinsip minimalisasi data pribadi: hanya nama, email, kampus, dan alamat pengiriman (opsional untuk pickup) yang diproses untuk pemenuhan transaksi.\n'
                    '2. Seluruh komunikasi data dilindungi enkripsi HTTPS/SSL dan autentikasi aman Supabase.\n'
                    '3. Pengguna berhak memperbarui atau menghapus data profil kapan saja, dan data tidak pernah dijual kepada pihak ketiga.',
              ),
              const SizedBox(height: 12),
              _policyCard(
                icon: Icons.gavel_outlined,
                title: 'Syarat & Ketentuan Penggunaan',
                color: AppColors.primaryText,
                body:
                    '1. Penjual wajib mencantumkan kondisi barang secara jujur dan menggunakan foto asli atau berlisensi bebas.\n'
                    '2. Dilarang menjual barang ilegal, berbahaya, atau melanggar hak cipta di lingkungan kampus.\n'
                    '3. Untuk keperluan demo mata kuliah E-Commerce, transaksi menggunakan Payment Gateway Sandbox dan data dummy sesuai ketentuan akademik.',
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _policyCard({
    required IconData icon,
    required String title,
    required Color color,
    required String body,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
