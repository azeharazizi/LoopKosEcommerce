import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../widgets/app_background.dart';
import '../widgets/loopkos_header.dart';
import '../widgets/main_shell.dart';
import '../widgets/ui_kit.dart';

class TransactionsScreen extends StatefulWidget {
  final Future<List<Map<String, dynamic>>> Function({required String role})?
      loader;

  const TransactionsScreen({super.key, this.loader});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _activeTab = 'buyer';
  String _filterStatus = 'all';
  String _orderSearch = '';
  final _orderSearchCtrl = TextEditingController();
  List<Map<String, dynamic>> _buyerTxs = [];
  List<Map<String, dynamic>> _sellerTxs = [];
  bool _isLoading = true;
  bool _hasError = false;
  String? _uploadingId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _orderSearchCtrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loader != widget.loader) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      late final List<List<Map<String, dynamic>>> results;
      if (widget.loader != null) {
        results = await Future.wait([
          widget.loader!(role: 'buyer'),
          widget.loader!(role: 'seller'),
        ]);
      } else {
        final token = readAuthOrNull(context)?.accessToken;
        if (token == null) {
          if (mounted) {
            setState(() {
              _buyerTxs = [];
              _sellerTxs = [];
              _isLoading = false;
            });
          }
          return;
        }
        results = await Future.wait([
          ApiService.getTransactions(token, role: 'buyer'),
          ApiService.getTransactions(token, role: 'seller'),
        ]);
      }

      if (!mounted) return;
      setState(() {
        _buyerTxs = results[0];
        _sellerTxs = results[1];
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _uploadProofForTx(String txId) async {
    final token = readAuthOrNull(context)?.accessToken;
    if (token == null) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _uploadingId = txId);
    try {
      final upload = await ApiService.uploadFile(
        token,
        picked,
        bucket: 'proofs',
      );
      await ApiService.updateTransaction(token, txId, {
        'status': 'payment_uploaded',
        'paymentProofUrl': upload['url'],
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bukti transfer berhasil dikirim')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengunggah: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _uploadingId = null);
    }
  }

  Future<void> _sellerAction(
    String txId,
    String newStatus, {
    String? rejectionReason,
  }) async {
    final token = readAuthOrNull(context)?.accessToken;
    if (token == null) return;
    try {
      await ApiService.updateTransaction(token, txId, {
        'status': newStatus,
        'rejectionReason': ?rejectionReason,
      });
      if (!mounted) return;
      final message = switch (newStatus) {
        'payment_verified' => 'Pembayaran dikonfirmasi',
        'shipped' => 'Pesanan dikirim & resi diperbarui',
        'completed' => 'Pesanan selesai',
        _ => 'Pembayaran ditolak',
      };
      readStoreOrNull(context)?.updateTransactionMeta(txId, {'status': newStatus});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  Future<void> _inputResiAction(String txId, String currentCourier) async {
    final courierCtrl = TextEditingController(
      text: currentCourier.isNotEmpty ? currentCourier : 'Antar ke Kos / GoSend',
    );
    final resiCtrl = TextEditingController(
      text: 'LPK-${DateTime.now().millisecondsSinceEpoch % 10000000}',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Input Kurir & Nomor Resi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: courierCtrl,
              style: TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Nama Kurir'),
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
            child: const Text('Simpan & Kirim'),
          ),
        ],
      ),
    );
    final courier = courierCtrl.text.trim();
    final resi = resiCtrl.text.trim();
    courierCtrl.dispose();
    resiCtrl.dispose();

    if (saved != true || resi.isEmpty || !mounted) return;
    readStoreOrNull(context)?.updateTransactionMeta(txId, {
      'courierName': courier,
      'trackingNumber': resi,
      'status': 'shipped',
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Resi $resi ($courier) berhasil disimpan')),
    );
  }

  Future<void> _submitReturnAction(Map<String, dynamic> tx) async {
    final store = readStoreOrNull(context);
    if (store == null) return;
    final auth = readAuthOrNull(context);
    final notesCtrl = TextEditingController();
    String selectedReason = 'Barang tidak sesuai deskripsi';
    const reasons = [
      'Barang tidak sesuai deskripsi',
      'Barang rusak / cacat saat diterima',
      'Kelengkapan item kurang',
      'Salah kirim barang',
    ];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Ajukan Retur Pesanan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih Alasan Retur',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: selectedReason,
                dropdownColor: AppColors.card,
                items: reasons
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedReason = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                style: TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Jelaskan detail kendala barang...',
                ),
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
              child: const Text('Kirim Pengajuan'),
            ),
          ],
        ),
      ),
    );
    final notes = notesCtrl.text.trim();
    notesCtrl.dispose();

    if (confirmed != true || !mounted) return;
    final items = List<Map<String, dynamic>>.from(tx['items'] ?? []);
    final itemSummary = items.isNotEmpty
        ? items.map((i) => (i['name'] ?? '').toString()).join(', ')
        : 'Pesanan #${tx['id']}';
    store.submitReturnRequest(
      transactionId: tx['id'].toString(),
      buyerName: auth?.user?.name ?? 'Pembeli LoopKos',
      itemSummary: itemSummary,
      reason: selectedReason,
      notes: notes.isEmpty ? '-' : notes,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pengajuan retur dikirim! Admin akan meninjau dalam 1×24 jam.'),
      ),
    );
  }

  Future<void> _submitOrderReviewAction(Map<String, dynamic> tx) async {
    final store = readStoreOrNull(context);
    if (store == null) return;
    final auth = readAuthOrNull(context);
    final items = List<Map<String, dynamic>>.from(tx['items'] ?? []);
    final firstItemId = items.isNotEmpty ? (items.first['id'] ?? '1').toString() : '1';
    final firstItemName = items.isNotEmpty
        ? (items.first['name'] ?? 'Produk LoopKos').toString()
        : 'Produk LoopKos';
    final commentCtrl = TextEditingController();
    double rating = 5.0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Ulasan · $firstItemName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final s = i + 1;
                  return IconButton(
                    onPressed: () => setDialogState(() => rating = s.toDouble()),
                    icon: Icon(
                      s <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: AppColors.warning,
                      size: 28,
                    ),
                  );
                }),
              ),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                style: TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Tulis ulasan jujur tentang barang & pengiriman...',
                ),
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
              child: const Text('Kirim Ulasan'),
            ),
          ],
        ),
      ),
    );
    final comment = commentCtrl.text.trim();
    commentCtrl.dispose();

    if (confirmed != true || comment.isEmpty || !mounted) return;
    store.addReview(
      firstItemId,
      ReviewModel(
        id: 'rev-${DateTime.now().millisecondsSinceEpoch}',
        userName: auth?.user?.name ?? 'Pembeli LoopKos',
        rating: rating,
        comment: comment,
        date: 'Baru saja',
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Terima kasih! Ulasan kamu sudah tampil di halaman produk.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = watchStoreOrNull(context);
    final enrichedBuyer =
        _buyerTxs.map((t) => store?.enrichTransaction(t) ?? t).toList();
    final enrichedSeller =
        _sellerTxs.map((t) => store?.enrichTransaction(t) ?? t).toList();

    final activeBuyer =
        enrichedBuyer.where((t) => t['status'] != 'expired').toList();
    final activeSeller =
        enrichedSeller.where((t) => t['status'] != 'expired').toList();
    final sellerPending =
        enrichedSeller.where((t) => t['status'] == 'payment_uploaded').length;

    final list = _activeTab == 'buyer' ? enrichedBuyer : enrichedSeller;
    var filtered = _filterStatus == 'all'
        ? list.where((t) => t['status'] != 'expired').toList()
        : _filterStatus == 'returns'
            ? list
                .where((t) =>
                    t['returnStatus'] != null &&
                    t['returnStatus'].toString().isNotEmpty)
                .toList()
            : list.where((t) => t['status'] == _filterStatus).toList();

    if (_orderSearch.trim().isNotEmpty) {
      final q = _orderSearch.trim().toLowerCase();
      filtered = filtered.where((t) {
        final idMatch = (t['id'] ?? '').toString().toLowerCase().contains(q);
        final items = List<Map<String, dynamic>>.from(t['items'] ?? []);
        final itemMatch = items.any(
          (i) => (i['name'] ?? '').toString().toLowerCase().contains(q),
        );
        return idMatch || itemMatch;
      }).toList();
    }

    const filters = [
      {'id': 'all', 'label': 'Semua'},
      {'id': 'pending_payment', 'label': 'Menunggu Bayar'},
      {'id': 'payment_uploaded', 'label': 'Bukti Dikirim'},
      {'id': 'payment_verified', 'label': 'Diverifikasi'},
      {'id': 'shipped', 'label': 'Dikirim'},
      {'id': 'completed', 'label': 'Selesai'},
      {'id': 'returns', 'label': 'Retur'},
      {'id': 'cancelled', 'label': 'Dibatalkan'},
    ];

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const LoopKosHeader(
          currentRoute: '/transactions',
          title: 'Transaksi',
        ),
        body: RefreshIndicator(
          color: AppColors.primaryText,
          backgroundColor: AppColors.card,
          onRefresh: _load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: ResponsiveContainer(
              maxWidth: 920,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RIWAYAT',
                            style: TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Transaksi',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Kelola pembelian dan penjualan kamu',
                            style: TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _load,
                      icon: Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                      label: const Text('Muat Ulang'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Tab Switcher
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _tabBtn('buyer', 'Pembelian Saya', activeBuyer.length),
                      _tabBtn(
                        'seller',
                        'Pesanan Masuk',
                        sellerPending > 0 ? sellerPending : activeSeller.length,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Search Orders Bar (ala TikTok Shop)
                if (store != null) ...[
                  TextField(
                    controller: _orderSearchCtrl,
                    onChanged: (v) => setState(() => _orderSearch = v),
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Cari pesanan berdasarkan nama barang atau ID...',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: AppColors.mutedForeground,
                      ),
                      suffixIcon: _orderSearch.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _orderSearchCtrl.clear();
                                setState(() => _orderSearch = '');
                              },
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.mutedForeground,
                              ),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // Filter chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: filters.map((f) {
                      final active = _filterStatus == f['id'];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f['label']!),
                          selected: active,
                          materialTapTargetSize: MaterialTapTargetSize.padded,
                          onSelected: (_) =>
                              setState(() => _filterStatus = f['id']!),
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surfaceElevated,
                          side: BorderSide(
                            color: active
                                ? AppColors.primaryText
                                : AppColors.border,
                          ),
                          labelStyle: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),

                if (_isLoading)
                  const Column(
                    children: [
                      ShimmerBox(height: 168, radius: 16),
                      SizedBox(height: 14),
                      ShimmerBox(height: 168, radius: 16),
                    ],
                  )
                else if (_hasError)
                  ErrorStateView(
                    message:
                        'Gagal memuat riwayat transaksi. Periksa koneksi lalu coba lagi.',
                    onRetry: _load,
                  )
                else if (filtered.isEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EmptyStateView(
                        icon: _activeTab == 'buyer'
                            ? Icons.shopping_bag_outlined
                            : Icons.storefront_outlined,
                        title: _activeTab == 'buyer'
                            ? 'Belum ada pesanan di tab ini'
                            : 'Belum ada pesanan masuk',
                        subtitle: _activeTab == 'buyer'
                            ? 'Yuk eksplor barang kos hemat sekampus!'
                            : 'Pesanan dari pembeli akan muncul di sini.',
                      ),
                      // "Kamu Mungkin Suka" recommendations on empty order tab (ala TikTok Shop)
                      if (store != null && store.catalogProducts.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(
                          'KAMU MUNGKIN SUKA',
                          style: TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 102,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: store.catalogProducts.take(6).length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (ctx, i) {
                              final p = store.catalogProducts[i];
                              return SizedBox(
                                width: 200,
                                child: AppCard(
                                  padding: const EdgeInsets.all(10),
                                  onTap: () => Navigator.of(context).pushNamed(
                                    '/product',
                                    arguments: p['id'].toString(),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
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
                                        (p['sellerCampus'] ?? '').toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppColors.mutedForeground,
                                          fontSize: 11,
                                        ),
                                      ),
                                      Text(
                                        AppConstants.formatRp(
                                          (p['price'] as num?) ?? 0,
                                        ),
                                        style: TextStyle(
                                          color: AppColors.priceGreen,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  )
                else
                  ...filtered.map(
                    (tx) => _TxCard(
                      tx: tx,
                      isSeller: _activeTab == 'seller',
                      isUploading: _uploadingId == tx['id'].toString(),
                      onUploadProof: () =>
                          _uploadProofForTx(tx['id'].toString()),
                      onVerify: () =>
                          _sellerAction(tx['id'].toString(), 'payment_verified'),
                      onComplete: () =>
                          _sellerAction(tx['id'].toString(), 'completed'),
                      onInputResi: () => _inputResiAction(
                        tx['id'].toString(),
                        (tx['courierName'] ?? '').toString(),
                      ),
                      onConfirmReceived: () {
                        readStoreOrNull(context)?.updateTransactionMeta(
                          tx['id'].toString(),
                          {'status': 'completed'},
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Pesanan ditandai diterima & selesai!'),
                          ),
                        );
                      },
                      onWriteReview: () => _submitOrderReviewAction(tx),
                      onRequestReturn: () => _submitReturnAction(tx),
                      onReject: (reason) => _sellerAction(
                        tx['id'].toString(),
                        'cancelled',
                        rejectionReason: reason,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(String id, String label, int badge) {
    final active = _activeTab == id;
    return Expanded(
      child: Material(
        color: active ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: () => setState(() {
            _activeTab = id;
            _filterStatus = 'all';
          }),
          borderRadius: BorderRadius.circular(999),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (badge > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? Colors.white.withValues(alpha: 0.22)
                            : AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$badge',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TxCard extends StatelessWidget {
  final Map<String, dynamic> tx;
  final bool isSeller;
  final bool isUploading;
  final VoidCallback onUploadProof;
  final VoidCallback onVerify;
  final VoidCallback onComplete;
  final VoidCallback onInputResi;
  final VoidCallback onConfirmReceived;
  final VoidCallback onWriteReview;
  final VoidCallback onRequestReturn;
  final void Function(String reason) onReject;

  const _TxCard({
    required this.tx,
    required this.isSeller,
    required this.isUploading,
    required this.onUploadProof,
    required this.onVerify,
    required this.onComplete,
    required this.onInputResi,
    required this.onConfirmReceived,
    required this.onWriteReview,
    required this.onRequestReturn,
    required this.onReject,
  });

  StatusBadge _buildStatusBadge(String status) {
    switch (status) {
      case 'pending_payment':
        return const StatusBadge(
          label: 'Menunggu Pembayaran',
          color: AppColors.warning,
          icon: Icons.schedule_rounded,
        );
      case 'payment_uploaded':
        return StatusBadge(
          label: 'Bukti Dikirim',
          color: AppColors.primaryText,
          icon: Icons.upload_file_rounded,
        );
      case 'payment_verified':
        return const StatusBadge(
          label: 'Pembayaran Terverifikasi',
          color: AppColors.primaryBright,
          icon: Icons.verified_outlined,
        );
      case 'shipped':
        return StatusBadge(
          label: 'Sedang Dikirim',
          color: AppColors.primaryText,
          icon: Icons.local_shipping_outlined,
        );
      case 'completed':
        return const StatusBadge(
          label: 'Selesai',
          color: AppColors.success,
          icon: Icons.check_circle_outline_rounded,
        );
      case 'cancelled':
        return const StatusBadge(
          label: 'Dibatalkan',
          color: AppColors.destructive,
          icon: Icons.cancel_outlined,
        );
      default:
        return StatusBadge(
          label: status,
          color: AppColors.mutedForeground,
        );
    }
  }

  Future<void> _showProofDialog(BuildContext context, String proofUrl) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final maxImgHeight = math.min(
          380.0,
          math.max(120.0, MediaQuery.sizeOf(ctx).height * 0.42),
        );
        return Dialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.border),
          ),
          insetPadding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Bukti Transfer',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      tooltip: 'Tutup',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    constraints: BoxConstraints(maxHeight: maxImgHeight),
                    color: AppColors.surfaceElevated,
                    child: InteractiveViewer(
                      minScale: 0.8,
                      maxScale: 4.0,
                      child: Image.network(
                        proofUrl,
                        fit: BoxFit.contain,
                        loadingBuilder: (_, child, progress) {
                          if (progress == null) return child;
                          return SizedBox(
                            height: math.min(220.0, maxImgHeight),
                            child: Center(
                              child: ShimmerBox(
                                height: math.min(220.0, maxImgHeight),
                                radius: 12,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, _, _) => SizedBox(
                          height: math.min(200.0, maxImgHeight),
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.broken_image_outlined,
                                    size: 36,
                                    color: AppColors.mutedForeground,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Gagal memuat gambar bukti transfer.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.mutedForeground,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => launchExternalUri(
                          ctx,
                          Uri.parse(proofUrl),
                          external: true,
                          failureMessage:
                              'Tidak dapat membuka bukti transfer.',
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Buka di Browser', maxLines: 1),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Text('Tutup'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showTrackingTimelineDialog(
    BuildContext context,
    Map<String, dynamic> tx,
  ) async {
    final status = (tx['status'] ?? 'pending_payment').toString();
    final stepRank = switch (status) {
      'completed' => 4,
      'shipped' => 3,
      'payment_verified' => 2,
      'payment_uploaded' => 1,
      _ => 0,
    };
    final steps = [
      (title: 'Pesanan Dibuat', sub: 'Order #${tx['id']} tercatat di sistem'),
      (title: 'Pembayaran Diverifikasi', sub: 'Metode: ${tx['paymentMethod'] ?? 'manual'}'),
      (title: 'Diserahkan ke Kurir', sub: 'Pengiriman: ${tx['courierName'] ?? 'Antar ke Kos / GoSend'}'),
      (title: 'Dalam Pengiriman', sub: 'No. Resi: ${tx['trackingNumber'] ?? '-'}'),
      (title: 'Pesanan Diterima & Selesai', sub: 'Terima kasih telah mendukung ekonomi sirkular!'),
    ];

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.local_shipping_outlined,
                color: AppColors.primaryBright, size: 22),
            SizedBox(width: 8),
            Text('Lacak Pengiriman'),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(steps.length, (i) {
              final done = i <= stepRank;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      done
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: done
                          ? AppColors.priceGreen
                          : AppColors.mutedForeground,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[i].title,
                            style: TextStyle(
                              color: done
                                  ? AppColors.textPrimary
                                  : AppColors.mutedForeground,
                              fontWeight:
                                  done ? FontWeight.bold : FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            steps[i].sub,
                            style: TextStyle(
                              color: AppColors.mutedForeground,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _showInvoiceDialog(
    BuildContext context,
    Map<String, dynamic> tx,
  ) async {
    final items = List<Map<String, dynamic>>.from(tx['items'] ?? []);
    final total = (tx['totalPrice'] as num?)?.toInt() ?? 0;
    final fee = (tx['deliveryFee'] as num?)?.toInt() ?? 0;
    final vDisc = (tx['voucherDiscount'] as num?)?.toInt() ?? 0;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.receipt_long_rounded,
                color: AppColors.primaryBright, size: 22),
            SizedBox(width: 8),
            Text('Invoice Digital LoopKos'),
          ],
        ),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'No. Pesanan: ${tx['id']}',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Penjual: ${tx['sellerName'] ?? '-'} · Metode: ${tx['paymentMethod'] ?? 'manual'}',
                  style: TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 12,
                  ),
                ),
                const Divider(height: 18),
                ...items.map(
                  (it) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${it['name']} (x${it['qty'] ?? 1})',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Text(
                          AppConstants.formatRp((it['price'] as num?) ?? 0),
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Ongkos Kirim',
                        style: TextStyle(
                            color: AppColors.mutedForeground, fontSize: 12)),
                    Text(
                      fee == 0 ? 'Gratis' : AppConstants.formatRp(fee),
                      style: TextStyle(
                          color: AppColors.textPrimary, fontSize: 12),
                    ),
                  ],
                ),
                if (vDisc > 0) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Voucher (${tx['voucherCode'] ?? ''})',
                          style: TextStyle(
                              color: AppColors.priceGreen, fontSize: 12)),
                      Text('-${AppConstants.formatRp(vDisc)}',
                          style: TextStyle(
                              color: AppColors.priceGreen, fontSize: 12)),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TOTAL BAYAR',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      AppConstants.formatRp(total),
                      style: TextStyle(
                        color: AppColors.priceGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _openRejectDialog(BuildContext context) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectPaymentDialog(),
    );
    if (reason != null) {
      onReject(reason);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = (tx['status'] ?? 'pending_payment').toString();
    final items = List<Map<String, dynamic>>.from(tx['items'] ?? []);
    final total = (tx['totalPrice'] as num?)?.toInt() ?? 0;
    final proofUrl = tx['paymentProofUrl']?.toString();
    final sellerPhone = tx['sellerPhone']?.toString();
    final txId = (tx['id'] ?? '').toString();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      txId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusBadge(status),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              (item['name'] ?? '').toString(),
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppConstants.formatRp((item['price'] as num?) ?? 0),
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total',
                        style: TextStyle(
                          color: AppColors.mutedForeground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        AppConstants.formatRp(total),
                        style: TextStyle(
                          color: AppColors.priceGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  if (tx['trackingNumber'] != null &&
                      tx['trackingNumber'].toString().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.local_shipping_outlined,
                            size: 18,
                            color: AppColors.primaryText,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (tx['courierName'] ?? 'Kurir').toString(),
                                  style: TextStyle(
                                    color: AppColors.mutedForeground,
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  'Resi: ${tx['trackingNumber']}',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                _showTrackingTimelineDialog(context, tx),
                            tooltip: 'Lacak Pengiriman',
                            icon: Icon(
                              Icons.timeline_rounded,
                              size: 18,
                              color: AppColors.priceGreen,
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: tx['trackingNumber'].toString(),
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Nomor resi disalin'),
                                ),
                              );
                            },
                            tooltip: 'Salin nomor resi',
                            icon: Icon(
                              Icons.copy_rounded,
                              size: 18,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _showInvoiceDialog(context, tx),
                      icon: const Icon(Icons.receipt_long_outlined, size: 16),
                      label: const Text('Lihat Invoice'),
                    ),
                  ),
                  if (tx['returnStatus'] != null &&
                      tx['returnStatus'].toString().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'Status Retur: ${tx['returnStatus'].toString().toUpperCase()}',
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  if (proofUrl != null && proofUrl.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () => _showProofDialog(context, proofUrl),
                      icon: const Icon(Icons.visibility_outlined, size: 18),
                      label: const Text('Lihat Bukti Transfer'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                  ],
                  if (!isSeller && status == 'pending_payment') ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pushNamed(
                        '/payment',
                        arguments: txId,
                      ),
                      icon: const Icon(Icons.payments_outlined, size: 18),
                      label: const Text('Bayar / Info Rekening'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (sellerPhone != null && sellerPhone.isNotEmpty) ...[
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                final wa =
                                    AppConstants.formatPhoneForWa(sellerPhone);
                                final msg = Uri.encodeComponent(
                                  'Halo, ini tindak lanjut pesanan LoopKos ID: $txId.',
                                );
                                launchExternalUri(
                                  context,
                                  Uri.parse('https://wa.me/$wa?text=$msg'),
                                  external: true,
                                  failureMessage:
                                      'Tidak dapat membuka WhatsApp.',
                                );
                              },
                              icon: const Icon(Icons.chat_outlined, size: 18),
                              label: const Text('Hubungi'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                backgroundColor: AppColors.whatsapp,
                                foregroundColor: AppColors.background,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: isUploading ? null : onUploadProof,
                            icon: const Icon(Icons.upload_rounded, size: 18),
                            label: Text(
                              isUploading ? 'Mengunggah...' : 'Upload Bukti',
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else if (isSeller && status == 'payment_uploaded') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: onVerify,
                            icon: const Icon(
                              Icons.check_circle_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Konfirmasi'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              backgroundColor: AppColors.success,
                              foregroundColor: AppColors.background,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openRejectDialog(context),
                            icon: const Icon(
                              Icons.block_rounded,
                              size: 18,
                              color: Color(0xFFF87171),
                            ),
                            label: const Text(
                              'Tolak',
                              style: TextStyle(color: Color(0xFFF87171)),
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              side: BorderSide(
                                color: AppColors.destructive.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else if (isSeller && status == 'payment_verified') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onInputResi,
                            icon: const Icon(Icons.local_shipping_outlined, size: 18),
                            label: const Text('Input Resi'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: onComplete,
                            icon: const Icon(Icons.done_all_rounded, size: 18),
                            label: const Text('Selesaikan'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ] else if (isSeller && status == 'shipped') ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: onComplete,
                      icon: const Icon(Icons.done_all_rounded, size: 18),
                      label: const Text('Tandai Selesai'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                  ] else if (!isSeller && status == 'shipped') ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: onConfirmReceived,
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: const Text('Pesanan Diterima'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ] else if (!isSeller && status == 'completed') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: onWriteReview,
                            icon: const Icon(Icons.star_outline_rounded, size: 18),
                            label: const Text('Tulis Ulasan'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(48, 44),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: tx['returnStatus'] != null
                                ? null
                                : onRequestReturn,
                            icon: const Icon(Icons.assignment_return_outlined, size: 18),
                            label: Text(
                              tx['returnStatus'] != null
                                  ? 'Retur Diajukan'
                                  : 'Ajukan Retur',
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 44),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Quick Review 5-Star Strip + Buy Again (ala TikTok Shop)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Quick review',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          ...List.generate(
                            5,
                            (i) => InkWell(
                              onTap: onWriteReview,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 2),
                                child: Icon(
                                  Icons.star_outline_rounded,
                                  size: 20,
                                  color: AppColors.warning,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => MainShell.switchTab(context, 0),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(64, 32),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text(
                              'Beli Lagi',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RejectPaymentDialog extends StatefulWidget {
  const _RejectPaymentDialog();

  @override
  State<_RejectPaymentDialog> createState() => _RejectPaymentDialogState();
}

class _RejectPaymentDialogState extends State<_RejectPaymentDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tolak Pembayaran'),
      content: TextField(
        controller: _ctrl,
        style: TextStyle(color: AppColors.textPrimary),
        decoration: const InputDecoration(
          hintText: 'Alasan penolakan (opsional)',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _ctrl.text.trim().isEmpty
                ? 'Bukti pembayaran tidak valid.'
                : _ctrl.text.trim();
            Navigator.pop(context, text);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.destructive,
            foregroundColor: Colors.white,
          ),
          child: const Text('Ya, Tolak'),
        ),
      ],
    );
  }
}
