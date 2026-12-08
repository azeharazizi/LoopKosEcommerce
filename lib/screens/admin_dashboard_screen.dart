import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../providers/ecommerce_store_provider.dart';
import '../widgets/app_background.dart';
import '../widgets/loopkos_header.dart';
import '../widgets/ui_kit.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) readStoreOrNull(context)?.syncFromSupabase();
    });
  }

  Future<void> _openInputResiDialog(
    BuildContext context,
    EcommerceStoreProvider store,
    Map<String, dynamic> tx,
  ) async {
    final courierCtrl = TextEditingController(
      text: (tx['courierName'] ?? 'Antar ke Kos / GoSend').toString(),
    );
    final resiCtrl = TextEditingController(
      text: (tx['trackingNumber'] ??
              'LPK-${DateTime.now().millisecondsSinceEpoch % 10000000}')
          .toString(),
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Input Resi · ${tx['id']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: courierCtrl,
              style: TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Kurir'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: resiCtrl,
              style: TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Nomor Resi'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan Resi'),
          ),
        ],
      ),
    );
    final courier = courierCtrl.text.trim();
    final resi = resiCtrl.text.trim();
    courierCtrl.dispose();
    resiCtrl.dispose();

    if (confirmed != true || resi.isEmpty || !context.mounted) return;
    store.updateTransactionMeta(tx['id'].toString(), {
      'courierName': courier,
      'trackingNumber': resi,
      'status': 'shipped',
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Resi $resi disimpan & status diubah ke Dikirim')),
    );
  }

  Future<void> _showExportCsvDialog(
    BuildContext context,
    EcommerceStoreProvider store,
  ) async {
    final csv = store.exportSalesCsv();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Laporan Penjualan (CSV)'),
        content: SingleChildScrollView(
          child: SelectableText(
            csv,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontFamily: 'monospace',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: csv));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Laporan CSV disalin! Siap ditempel ke Excel/Sheets.'),
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Salin CSV'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<EcommerceStoreProvider>();
    final auth = watchAuthOrNull(context);
    final isAdmin = auth?.user?.isAdmin ?? false;

    if (auth != null && !isAdmin) {
      return AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const LoopKosHeader(
            currentRoute: '/admin',
            title: 'Panel Admin LoopKos',
            showBack: true,
          ),
          body: EmptyStateView(
            icon: Icons.lock_outline_rounded,
            title: 'Akses Khusus Admin',
            subtitle:
                'Halaman ini hanya dapat diakses oleh akun Admin LoopKos (admin@loopkos.id atau azharaziziwork@gmail.com).',
            actionLabel:
                auth.user == null ? 'Masuk Akun Admin' : 'Kembali ke Beranda',
            onAction: () {
              if (auth.user == null) {
                Navigator.of(context).pushReplacementNamed('/login');
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
        ),
      );
    }

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const LoopKosHeader(
          currentRoute: '/admin',
          title: 'Panel Admin LoopKos',
          showBack: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: ResponsiveContainer(
            maxWidth: 1100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Admin Mode Banner
              AppCard(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderColor: AppColors.warning.withValues(alpha: 0.40),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.admin_panel_settings_rounded,
                      color: AppColors.warning,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Mode Admin (Live Supabase) · Kelola Analitik (Traffic, Konversi, AOV), Pesanan & Resi, Stok Katalog, dan Retur.',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: store.isSyncing
                          ? null
                          : () => store.syncFromSupabase(),
                      tooltip: 'Sinkronkan dari Supabase',
                      icon: Icon(
                        Icons.refresh_rounded,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Section Tabs
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _tabChip(0, 'Analitik & Laporan', Icons.analytics_outlined),
                    _tabChip(
                      1,
                      'Pesanan (${store.totalOrders})',
                      Icons.local_shipping_outlined,
                    ),
                    _tabChip(
                      2,
                      'Produk & Stok (${store.catalogProducts.length})',
                      Icons.inventory_2_outlined,
                    ),
                    _tabChip(
                      3,
                      'Retur (${store.returnRequests.length})',
                      Icons.assignment_return_outlined,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_tabIndex == 0) _buildAnalyticsTab(context, store),
              if (_tabIndex == 1) _buildOrdersTab(context, store),
              if (_tabIndex == 2) _buildInventoryTab(store),
              if (_tabIndex == 3) _buildReturnsTab(context, store),
            ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabChip(int index, String label, IconData icon) {
    final active = _tabIndex == index;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: active,
        onSelected: (_) => setState(() => _tabIndex = index),
        avatar: Icon(
          icon,
          size: 16,
          color: active ? Colors.white : AppColors.textSecondary,
        ),
        label: Text(label),
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.surfaceElevated,
        side: BorderSide(
          color: active ? AppColors.primaryBright : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: active ? Colors.white : AppColors.textSecondary,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab(
    BuildContext context,
    EcommerceStoreProvider store,
  ) {
    final desktop = isDesktopViewport(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: desktop ? 4 : 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: desktop ? 1.7 : 1.55,
          children: [
            _kpiCard(
              'Traffic (Kunjungan)',
              '${store.pageViews}',
              'Sesi web & katalog',
              Icons.visibility_outlined,
              AppColors.primaryText,
            ),
            _kpiCard(
              'Conversion Rate',
              '${store.conversionRate.toStringAsFixed(2)}%',
              '${store.totalOrders} pesanan berhasil',
              Icons.trending_up_rounded,
              AppColors.priceGreen,
            ),
            _kpiCard(
              'AOV (Rata-rata Order)',
              AppConstants.formatRp(store.averageOrderValue),
              'Nilai rata-rata transaksi',
              Icons.shopping_bag_outlined,
              AppColors.warning,
            ),
            _kpiCard(
              'Total GMV',
              AppConstants.formatRp(store.totalGmv),
              '${store.voucherUsages} voucher terpakai',
              Icons.payments_outlined,
              AppColors.priceGreen,
            ),
          ],
        ),
        const SizedBox(height: 14),
        AppCard(
          color: AppColors.success.withValues(alpha: 0.12),
          borderColor: AppColors.success.withValues(alpha: 0.40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.eco_outlined, color: AppColors.priceGreen, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Dampak Ekonomi Sirkular Platform',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sampah Dicegah',
                          style: TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${store.totalWasteSavedKg.toStringAsFixed(1)} kg',
                          style: TextStyle(
                            color: AppColors.priceGreen,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Emisi CO₂ Dihemat',
                          style: TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '${store.totalCo2SavedKg.toStringAsFixed(1)} kg',
                          style: TextStyle(
                            color: AppColors.priceGreen,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: () => _showExportCsvDialog(context, store),
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Export Laporan Penjualan (CSV)'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(48, 48),
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(
    String title,
    String value,
    String sub,
    IconData icon,
    Color color,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersTab(BuildContext context, EcommerceStoreProvider store) {
    final orders = store.allLocalTransactions;
    if (orders.isEmpty) {
      return const EmptyStateView(
        icon: Icons.receipt_long_outlined,
        title: 'Belum ada pesanan',
        subtitle: 'Pesanan dari pembeli akan muncul otomatis di sini.',
      );
    }

    return Column(
      children: orders.map((tx) {
        final status = (tx['status'] ?? 'pending_payment').toString();
        final resi = tx['trackingNumber']?.toString();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      (tx['id'] ?? '').toString(),
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    StatusBadge(
                      label: status.toUpperCase(),
                      color: status == 'completed'
                          ? AppColors.success
                          : status == 'shipped'
                              ? AppColors.primaryText
                              : AppColors.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Pembeli: ${tx['buyerName'] ?? 'Mahasiswa'} · Penjual: ${tx['sellerName'] ?? '-'}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Total: ${AppConstants.formatRp((tx['totalPrice'] as num?) ?? 0)} · Metode: ${tx['paymentMethod'] ?? 'manual'}',
                  style: TextStyle(
                    color: AppColors.priceGreen,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                if (resi != null && resi.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Kurir: ${tx['courierName'] ?? '-'} · Resi: $resi',
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (status == 'pending_payment' ||
                        status == 'payment_uploaded')
                      ElevatedButton.icon(
                        onPressed: () {
                          store.updateTransactionMeta(
                            tx['id'].toString(),
                            {'status': 'payment_verified'},
                          );
                        },
                        icon: const Icon(Icons.verified_outlined, size: 16),
                        label: const Text('Verifikasi Bayar'),
                      ),
                    if (status == 'payment_verified' || status == 'shipped')
                      OutlinedButton.icon(
                        onPressed: () => _openInputResiDialog(context, store, tx),
                        icon: const Icon(Icons.local_shipping_outlined, size: 16),
                        label: Text(resi == null ? 'Input Resi' : 'Ubah Resi'),
                      ),
                    if (status != 'completed' && status != 'cancelled')
                      ElevatedButton.icon(
                        onPressed: () {
                          store.updateTransactionMeta(
                            tx['id'].toString(),
                            {'status': 'completed'},
                          );
                        },
                        icon: const Icon(Icons.done_all_rounded, size: 16),
                        label: const Text('Selesai'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildInventoryTab(EcommerceStoreProvider store) {
    final products = store.catalogProducts;
    return Column(
      children: products.map((p) {
        final id = p['id'].toString();
        final stock = store.stockForProduct(
          id,
          fallback: (p['stock'] as num?)?.toInt() ?? 1,
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  AppConstants.categoryIconData(p['category']?.toString()),
                  color: AppColors.primaryText,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (p['name'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${AppConstants.formatRp((p['price'] as num?) ?? 0)} · ${p['sellerCampus'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => store.adjustStock(id, -1),
                  icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                  color: AppColors.textSecondary,
                ),
                Text(
                  '$stock',
                  style: TextStyle(
                    color: stock == 0
                        ? const Color(0xFFF87171)
                        : AppColors.priceGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                IconButton(
                  onPressed: () => store.adjustStock(id, 1),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                  color: AppColors.primaryText,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildReturnsTab(BuildContext context, EcommerceStoreProvider store) {
    final returns = store.returnRequests;
    if (returns.isEmpty) {
      return const EmptyStateView(
        icon: Icons.assignment_return_outlined,
        title: 'Tidak ada pengajuan retur',
        subtitle: 'Pengajuan retur dari pembeli akan muncul di sini.',
      );
    }

    return Column(
      children: returns.map((r) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${r.id} · ${r.transactionId}',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    StatusBadge(
                      label: r.status.toUpperCase(),
                      color: r.status == 'approved'
                          ? AppColors.success
                          : r.status == 'rejected'
                              ? AppColors.destructive
                              : AppColors.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${r.itemSummary} (${r.buyerName})',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Alasan: ${r.reason}\nCatatan: ${r.notes}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                if (r.status == 'pending') ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            store.updateReturnStatus(r.id, 'approved');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Retur ${r.id} disetujui')),
                            );
                          },
                          icon: const Icon(Icons.check_rounded, size: 16),
                          label: const Text('Setujui Retur'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            store.updateReturnStatus(r.id, 'rejected');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Retur ${r.id} ditolak')),
                            );
                          },
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('Tolak'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
