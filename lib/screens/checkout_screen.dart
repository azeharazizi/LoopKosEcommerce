import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../providers/ecommerce_store_provider.dart';
import '../services/api_service.dart';
import '../widgets/app_background.dart';
import '../widgets/loopkos_header.dart';
import '../widgets/main_shell.dart';
import '../widgets/ui_kit.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _deliveryMethod = 'pickup';
  String _courierName = 'Antar ke Kos Pembeli';
  String _paymentMethod = 'ewallet'; // ewallet | manual_transfer | cod
  String _ewalletProvider = 'GoPay'; // GoPay | ShopeePay | DANA
  late final TextEditingController _addressCtrl;
  final _notesCtrl = TextEditingController();
  final _voucherCtrl = TextEditingController();
  final Set<String> _deselectedIds = {};
  VoucherModel? _appliedVoucher;
  String? _voucherError;
  bool _isSubmitting = false;

  static const Map<String, ({int fee, String eta})> _courierOptions = {
    'Antar ke Kos Pembeli': (fee: 15000, eta: 'Hari ini · diantar penjual/kurir kos'),
    'GoSend / GrabExpress': (fee: 20000, eta: 'Instant 30–60 menit via ojol'),
  };

  int get _deliveryFee =>
      _deliveryMethod == 'courier' ? (_courierOptions[_courierName]?.fee ?? 15000) : 0;

  String get _resolvedCourierLabel => switch (_deliveryMethod) {
        'meetup' => 'Ketemuan di 1 Tempat (Kampus)',
        'courier' => _courierName,
        _ => 'Ambil di Kos Pemilik (Pickup)',
      };

  List<CartItem> _selectedItems(CartProvider cart) =>
      cart.items.where((i) => !_deselectedIds.contains(i.id)).toList();

  int _selectedSubtotal(List<CartItem> items) =>
      items.fold<int>(0, (sum, i) => sum + i.lineTotal);

  int _selectedBundleDiscount(List<CartItem> items) =>
      items.fold<int>(0, (sum, i) => sum + (math.max(0, i.discount) * i.quantity));

  @override
  void initState() {
    super.initState();
    final campus = readAuthOrNull(context)?.user?.campus ?? '';
    _addressCtrl = TextEditingController(text: campus);
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    _voucherCtrl.dispose();
    super.dispose();
  }

  void _applyVoucher(int subtotal, [String? presetCode]) {
    final code = (presetCode ?? _voucherCtrl.text).trim().toUpperCase();
    if (presetCode != null) {
      _voucherCtrl.text = code;
    }
    if (code.isEmpty) {
      setState(() {
        _appliedVoucher = null;
        _voucherError = null;
      });
      return;
    }
    final found = EcommerceStoreProvider.availableVouchers
        .where((v) => v.code == code)
        .firstOrNull;
    if (found == null) {
      setState(() {
        _appliedVoucher = null;
        _voucherError = 'Kode voucher "$code" tidak ditemukan.';
      });
      return;
    }
    if (subtotal < found.minPurchase) {
      setState(() {
        _appliedVoucher = null;
        _voucherError =
            'Minimal belanja ${AppConstants.formatRp(found.minPurchase)} untuk voucher ini.';
      });
      return;
    }
    setState(() {
      _appliedVoucher = found;
      _voucherError = null;
    });
  }

  bool _hasMixedSellers(CartProvider cart) {
    if (cart.items.length <= 1) return false;
    final sellers = cart.items.map((i) {
      final id = i.sellerId.trim();
      if (id.isNotEmpty) return id;
      return CartProvider.resolveSellerId(
        sellerName: i.sellerName,
        itemId: i.id,
      );
    }).toSet();
    return sellers.length > 1;
  }

  Future<void> _handleCheckout() async {
    final auth = readAuthOrNull(context);
    final cart = context.read<CartProvider>();
    final store = readStoreOrNull(context);

    if (auth == null || auth.accessToken == null || auth.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan masuk terlebih dahulu untuk checkout.')),
      );
      Navigator.of(context).pushNamed('/login');
      return;
    }
    if (cart.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keranjang kamu masih kosong.')),
      );
      return;
    }
    if (store == null && _hasMixedSellers(cart)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keranjang hanya dapat berisi barang dari satu penjual.'),
        ),
      );
      return;
    }
    if (_deliveryMethod == 'courier' && _addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi alamat pengiriman terlebih dahulu.')),
      );
      return;
    }

    final chosenItems = _selectedItems(cart);
    if (chosenItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Centang minimal 1 barang untuk checkout.')),
      );
      return;
    }

    final deliveryFee = _deliveryFee;
    final subtotal = _selectedSubtotal(chosenItems);
    final voucherDiscount = _appliedVoucher?.calculateDiscount(subtotal) ?? 0;
    final total = math.max(0, subtotal + deliveryFee - voucherDiscount);

    setState(() => _isSubmitting = true);
    try {
      final first = chosenItems.first;
      final itemsPayload = chosenItems
          .map((i) => {
                'id': i.id,
                'name': i.name,
                'price': i.price,
                'discount': i.discount,
                'qty': i.quantity,
                'imageUrl': i.imageUrls.isNotEmpty ? i.imageUrls.first : null,
                'category': i.category,
                'isBundle': i.isBundle,
              })
          .toList();

      final resolvedPaymentMethod = _paymentMethod == 'ewallet'
          ? 'ewallet_${_ewalletProvider.toLowerCase()}'
          : _paymentMethod;
      final initialStatus =
          resolvedPaymentMethod == 'cod' ? 'payment_verified' : 'pending_payment';
      final gatewayRef = resolvedPaymentMethod == 'cod'
          ? 'COD-${DateTime.now().millisecondsSinceEpoch % 100000}'
          : null;

      final tx = await ApiService.createTransaction(auth.accessToken!, {
        'items': itemsPayload,
        'sellerId': first.sellerId,
        'sellerName': first.sellerName,
        'sellerPhone': first.sellerPhone,
        'totalPrice': total,
        'deliveryMethod': _deliveryMethod,
        'courierName': _resolvedCourierLabel,
        'deliveryAddress':
            _deliveryMethod == 'pickup' ? '' : _addressCtrl.text.trim(),
        'deliveryFee': deliveryFee,
        'paymentMethod': resolvedPaymentMethod,
        'voucherCode': _appliedVoucher?.code,
        'voucherDiscount': voucherDiscount,
        'notes': _notesCtrl.text.trim(),
      });

      final txId = tx['id'].toString();
      store?.decrementStockForItems(cart.items);
      store?.recordTransaction({
        ...tx,
        'id': txId,
        'buyerName': auth.user!.name,
        'status': initialStatus,
        'paymentMethod': resolvedPaymentMethod,
        'paymentGatewayRef': gatewayRef,
        'courierName': _resolvedCourierLabel,
        'voucherCode': _appliedVoucher?.code,
        'voucherDiscount': voucherDiscount,
        'totalPrice': total,
        'items': itemsPayload,
      });

      cart.clearCart();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan berhasil dibuat')),
      );
      Navigator.of(context).pushReplacementNamed(
        '/payment',
        arguments: txId,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal membuat pesanan: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final chosenItems = _selectedItems(cart);
    final subtotal = _selectedSubtotal(chosenItems);
    final bundleSavings = _selectedBundleDiscount(chosenItems);
    final deliveryFee = _deliveryFee;
    final voucherDiscount = _appliedVoucher?.calculateDiscount(subtotal) ?? 0;
    final totalSavings = bundleSavings + voucherDiscount;
    final total = math.max(0, subtotal + deliveryFee - voucherDiscount);

    if (cart.items.isEmpty) {
      return AppBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: const LoopKosHeader(
            currentRoute: '/checkout',
            title: 'Checkout',
            showBack: true,
          ),
          body: EmptyStateView(
            icon: Icons.shopping_cart_outlined,
            title: 'Keranjang Kosong',
            subtitle: 'Tambahkan barang dari beranda atau bundle sebelum melakukan checkout.',
            actionLabel: 'Mulai Belanja',
            onAction: () => MainShell.switchTab(context, 0),
          ),
        ),
      );
    }

    final primarySeller = cart.items.first;
    final store = watchStoreOrNull(context);
    final mixedSellers = store == null && _hasMixedSellers(cart);
    final sellerNames = cart.items.map((i) => i.sellerName).toSet().join(', ');
    final sellerInitial = primarySeller.sellerName.trim().isNotEmpty
        ? primarySeller.sellerName.trim()[0].toUpperCase()
        : 'P';

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const LoopKosHeader(
          currentRoute: '/checkout',
          title: 'Checkout',
          showBack: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: ResponsiveContainer(
            maxWidth: 860,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'PEMBELIAN',
                style: TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Tinjau Pesanan',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Periksa kembali barang dan metode pengiriman kamu',
                style: TextStyle(color: AppColors.mutedForeground, fontSize: 13),
              ),
              const SizedBox(height: 16),
              if (mixedSellers) ...[
                AppCard(
                  color: AppColors.warning.withValues(alpha: 0.14),
                  borderColor: AppColors.warning.withValues(alpha: 0.45),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.warning,
                        size: 22,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Keranjang berisi barang dari lebih dari satu penjual. Hapus sebagian barang agar hanya tersisa satu penjual sebelum checkout.',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                'Ringkasan Pesanan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int idx = 0; idx < cart.items.length; idx++) ...[
                      if (idx > 0) const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: !_deselectedIds.contains(cart.items[idx].id),
                              activeColor: AppColors.primary,
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              onChanged: (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _deselectedIds.remove(cart.items[idx].id);
                                  } else {
                                    _deselectedIds.add(cart.items[idx].id);
                                  }
                                });
                              },
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: cart.items[idx].imageUrls.isNotEmpty
                                  ? Image.network(
                                      cart.items[idx].imageUrls.first,
                                      fit: BoxFit.cover,
                                      cacheWidth: 160,
                                      filterQuality: FilterQuality.low,
                                      errorBuilder: (_, _, _) => Icon(
                                        AppConstants.categoryIconData(
                                          cart.items[idx].category,
                                        ),
                                        color: AppColors.primaryText,
                                        size: 26,
                                      ),
                                    )
                                  : Icon(
                                      AppConstants.categoryIconData(
                                        cart.items[idx].category,
                                      ),
                                      color: AppColors.primaryText,
                                      size: 26,
                                    ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cart.items[idx].name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cart.items[idx].sellerName,
                                    style: TextStyle(
                                      color: AppColors.mutedForeground,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    AppConstants.formatRp(
                                      cart.items[idx].lineTotal,
                                    ),
                                    style: TextStyle(
                                      color: AppColors.priceGreen,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _qtyButton(
                                        icon: Icons.remove_rounded,
                                        tooltip: 'Kurangi jumlah',
                                        onTap: () => cart.decrementQty(
                                          cart.items[idx].id,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: Text(
                                          '${cart.items[idx].quantity}',
                                          style: TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      _qtyButton(
                                        icon: Icons.add_rounded,
                                        tooltip: 'Tambah jumlah',
                                        onTap: () => cart.incrementQty(
                                          cart.items[idx].id,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  cart.removeItem(cart.items[idx].id),
                              tooltip: 'Hapus barang',
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              style: IconButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFF87171),
                                size: 22,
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
              Text(
                'Metode Pengiriman',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _deliveryOption(
                'pickup',
                'Ambil ke Kos Pemilik (Pickup)',
                'Gratis (Rp 0) — Ambil langsung di alamat kos penjual',
              ),
              const SizedBox(height: 10),
              _deliveryOption(
                'meetup',
                'Ketemuan di 1 Tempat (Titik Temu Kampus)',
                'Gratis (Rp 0) — COD / serah terima di area kampus',
              ),
              if (_deliveryMethod == 'meetup') ...[
                const SizedBox(height: 12),
                Text(
                  'Lokasi Titik Ketemuan',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _addressCtrl,
                  style: TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Kantin Pusat ITS / Perpustakaan / Gerbang Utama',
                  ),
                ),
              ],
              const SizedBox(height: 10),
              _deliveryOption(
                'courier',
                'Antar ke Kos Pembeli / GoSend',
                'Mulai Rp 15.000 — Diantar ke kos kamu atau via GoSend/GrabExpress',
              ),
              if (_deliveryMethod == 'courier') ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _courierOptions.entries.map((entry) {
                    final selected = _courierName == entry.key;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _courierName = entry.key),
                      label: Text(
                        '${entry.key} (${AppConstants.formatRp(entry.value.fee)} · ${entry.value.eta})',
                      ),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surfaceElevated,
                      side: BorderSide(
                        color: selected
                            ? AppColors.primaryBright
                            : AppColors.border,
                      ),
                      labelStyle: TextStyle(
                        color: selected
                            ? Colors.white
                            : AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Text(
                  'Alamat Pengiriman',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _addressCtrl,
                  style: TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Jl. Keputih Tegal No. 12, Sukolilo',
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'Metode Pembayaran',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _paymentOption(
                'ewallet',
                'E-Wallet (GoPay, ShopeePay, DANA)',
                'Nomor VA e-wallet penjual muncul setelah checkout lalu unggah bukti bayar',
                Icons.account_balance_wallet_outlined,
              ),
              if (_paymentMethod == 'ewallet') ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['GoPay', 'ShopeePay', 'DANA'].map((provider) {
                      final active = _ewalletProvider == provider;
                      return ChoiceChip(
                        label: Text(provider),
                        selected: active,
                        onSelected: (_) =>
                            setState(() => _ewalletProvider = provider),
                        selectedColor: AppColors.primary.withValues(alpha: 0.22),
                        backgroundColor: AppColors.surfaceElevated,
                        side: BorderSide(
                          color:
                              active ? AppColors.primaryBright : AppColors.border,
                        ),
                        labelStyle: TextStyle(
                          color: active
                              ? AppColors.primaryText
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              _paymentOption(
                'manual_transfer',
                'Transfer Bank Manual',
                'Nomor rekening penjual muncul setelah checkout lalu unggah bukti bayar',
                Icons.account_balance_outlined,
              ),
              const SizedBox(height: 8),
              _paymentOption(
                'cod',
                'COD (Bayar di Tempat / Sekampus)',
                'Bayar langsung saat serah terima barang di kos/kampus',
                Icons.handshake_outlined,
              ),
              const SizedBox(height: 20),
              Text(
                'Kode Voucher Promo',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _voucherCtrl,
                      textCapitalization: TextCapitalization.characters,
                      style: TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Masukkan kode (mis. IGLOOP10)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _applyVoucher(cart.totalPrice),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(92, 48),
                    ),
                    child: const Text('Pakai'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: EcommerceStoreProvider.availableVouchers.map((v) {
                  final active = _appliedVoucher?.code == v.code;
                  return ActionChip(
                    onPressed: () => _applyVoucher(cart.totalPrice, v.code),
                    avatar: Icon(
                      active
                          ? Icons.check_circle_rounded
                          : Icons.local_offer_outlined,
                      size: 15,
                      color: active
                          ? AppColors.priceGreen
                          : AppColors.primaryText,
                    ),
                    label: Text(v.code),
                    backgroundColor: active
                        ? AppColors.success.withValues(alpha: 0.16)
                        : AppColors.surfaceElevated,
                    side: BorderSide(
                      color: active ? AppColors.priceGreen : AppColors.border,
                    ),
                    labelStyle: TextStyle(
                      color: active
                          ? AppColors.priceGreen
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  );
                }).toList(),
              ),
              if (_voucherError != null) ...[
                const SizedBox(height: 6),
                Text(
                  _voucherError!,
                  style: const TextStyle(
                    color: Color(0xFFF87171),
                    fontSize: 12,
                  ),
                ),
              ] else if (_appliedVoucher != null) ...[
                const SizedBox(height: 6),
                Text(
                  'Voucher ${_appliedVoucher!.code} aktif: hemat ${AppConstants.formatRp(voucherDiscount)}!',
                  style: TextStyle(
                    color: AppColors.priceGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                'Catatan untuk Penjual (opsional)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                style: TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Tulis waktu pengambilan atau detail tambahan...',
                ),
              ),
              const SizedBox(height: 20),
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Rincian Harga',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Subtotal (${chosenItems.fold<int>(0, (s, i) => s + i.quantity)} barang dipilih)',
                          style: TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          AppConstants.formatRp(subtotal),
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _deliveryMethod == 'courier'
                              ? 'Ongkir ($_courierName)'
                              : 'Ongkos Kirim',
                          style: TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          deliveryFee == 0
                              ? 'Gratis'
                              : AppConstants.formatRp(deliveryFee),
                          style: TextStyle(
                            color: deliveryFee == 0
                                ? AppColors.priceGreen
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    if (voucherDiscount > 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Diskon Voucher (${_appliedVoucher!.code})',
                            style: TextStyle(
                              color: AppColors.priceGreen,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '-${AppConstants.formatRp(voucherDiscount)}',
                            style: TextStyle(
                              color: AppColors.priceGreen,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          AppConstants.formatRp(total),
                          style: TextStyle(
                            color: AppColors.priceGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    if (totalSavings > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.savings_outlined,
                              size: 18,
                              color: AppColors.priceGreen,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Yeay! Kamu hemat ${AppConstants.formatRp(totalSavings)} pada pesanan ini!',
                                style: TextStyle(
                                  color: AppColors.priceGreen,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: AppColors.primary,
                            child: Text(
                              sellerInitial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Penjual: $sellerNames',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            ),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.navBarBg,
            border: Border(top: BorderSide(color: AppColors.borderGlass)),
          ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Tagihan',
                        style: TextStyle(
                          color: AppColors.mutedForeground,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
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
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed:
                      (_isSubmitting || mixedSellers) ? null : _handleCheckout,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(160, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                  ),
                  child: Text(
                    _isSubmitting ? 'Memproses...' : 'Konfirmasi Pesanan',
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

  Widget _qtyButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Tooltip(
          message: tooltip,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 16, color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }

  Widget _paymentOption(
    String id,
    String label,
    String subtitle,
    IconData icon,
  ) {
    final active = _paymentMethod == id;
    return AppCard(
      onTap: () => setState(() => _paymentMethod = id),
      color: active ? AppColors.surfaceElevated : AppColors.card,
      borderColor: active ? AppColors.primaryText : AppColors.border,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(
            active
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: active ? AppColors.primaryText : AppColors.mutedForeground,
            size: 20,
          ),
          const SizedBox(width: 10),
          Icon(
            icon,
            color: active ? AppColors.primaryText : AppColors.textSecondary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _deliveryOption(String id, String label, String subtitle) {
    final active = _deliveryMethod == id;
    return AppCard(
      onTap: () => setState(() => _deliveryMethod = id),
      color: active ? AppColors.surfaceElevated : AppColors.card,
      borderColor: active ? AppColors.primaryText : AppColors.border,
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Icon(
              active
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: active ? AppColors.primaryText : AppColors.mutedForeground,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.mutedForeground,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
