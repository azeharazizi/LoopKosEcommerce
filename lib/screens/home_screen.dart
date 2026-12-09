import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../models/mock_data.dart';
import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../providers/ecommerce_store_provider.dart';
import '../services/api_service.dart';
import '../widgets/app_background.dart';
import '../widgets/loopkos_header.dart';
import '../widgets/main_shell.dart';
import '../widgets/ui_kit.dart';

class HomeScreen extends StatefulWidget {
  final Future<List<Map<String, dynamic>>> Function({
    String? category,
    String? search,
  })? loader;

  const HomeScreen({super.key, this.loader});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _catalogKey = GlobalKey();

  String? _selectedCategory;
  String? _selectedCampus;
  String _priceRange = 'all'; // all | under50 | 50to150 | over150
  String? _selectedCondition;
  String _searchQuery = '';
  String _sortBy = 'newest'; // newest | price_asc | price_desc | rating_desc
  bool _wishlistOnly = false;
  bool _hasSearchText = false;
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  final ValueNotifier<bool> _showScrollTop = ValueNotifier<bool>(false);

  static const _trendingKeywords = [
    'Meja Belajar',
    'Rice Cooker',
    'Setrika',
    'Buku Kalkulus',
    'Keranjang Laundry',
    'Panci',
  ];

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearchTextChanged);
    _scrollCtrl.addListener(_onScrollChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final store = readStoreOrNull(context);
      if (store != null) {
        store.trackPageView();
        store.syncFromSupabase();
        if (!store.promoPopupShown) {
          store.markPromoPopupShown();
          _maybeShowWelcomePromo();
        }
      }
    });
    _fetchProducts();
  }

  static const _promoNextShowKey = 'loopkos_promo_next_show_ms';

  Future<void> _maybeShowWelcomePromo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final nextShowMs = prefs.getInt(_promoNextShowKey) ?? 0;
      if (nowMs < nextShowMs) return;
      // Default cooldown: 5 minutes before showing again on refresh
      await prefs.setInt(
        _promoNextShowKey,
        nowMs + const Duration(minutes: 5).inMilliseconds,
      );
    } catch (_) {}

    await Future.delayed(const Duration(milliseconds: 650));
    if (mounted) {
      await _showWelcomePromoModal();
    }
  }

  Future<void> _markPromoClaimedCooldown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      // If user already claimed the voucher, don't bother them for 24 hours
      await prefs.setInt(
        _promoNextShowKey,
        nowMs + const Duration(hours: 24).inMilliseconds,
      );
    } catch (_) {}
  }

  Future<void> _showWelcomePromoModal() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0F2557),
                  Color(0xFF1D4ED8),
                  Color(0xFF059669),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 28,
                  offset: Offset(0, 14),
                ),
              ],
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.amber.withValues(alpha: 0.65),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bolt_rounded, color: Colors.amber, size: 15),
                          SizedBox(width: 4),
                          Text(
                            'PROMO PINDAHAN KOS 2026',
                            style: TextStyle(
                              color: Colors.amber,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      tooltip: 'Tutup promo',
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Klaim Voucher Hemat\nHingga Rp 25.000! 🎉',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Khusus mahasiswa kos! Belanja perlengkapan kos layak pakai sekampus + paket Bundle Hemat 1-Klik.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'IGLOOP10',
                            style: TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            'Potongan Rp 10.000',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      Divider(color: Colors.white24, height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'MABA2026',
                            style: TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            'Diskon 10% (maks. Rp 25rb)',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () {
                    Clipboard.setData(const ClipboardData(text: 'IGLOOP10'));
                    _markPromoClaimedCooldown();
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Kode voucher IGLOOP10 disalin! Tempel saat Checkout.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Klaim IGLOOP10 & Belanja Sekarang'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF0F172A),
                    minimumSize: const Size(double.infinity, 48),
                    textStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _onScrollChanged() {
    if (!_scrollCtrl.hasClients) return;
    final show = _scrollCtrl.offset > 360;
    if (show != _showScrollTop.value) {
      _showScrollTop.value = show;
    }
  }

  Future<void> _showCouponsModal() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.confirmation_number_outlined,
                color: AppColors.primaryBright, size: 22),
            SizedBox(width: 8),
            Text('Voucher & Kupon LoopKos'),
          ],
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: EcommerceStoreProvider.availableVouchers.map((v) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              v.code,
                              style: TextStyle(
                                color: AppColors.primaryText,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              v.title,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              'Min. belanja ${AppConstants.formatRp(v.minPurchase)}',
                              style: TextStyle(
                                color: AppColors.mutedForeground,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: v.code));
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Kode ${v.code} disalin! Pakai saat Checkout.',
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(72, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        child: const Text('Salin'),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScrollChanged);
    _searchCtrl.removeListener(_onSearchTextChanged);
    _showScrollTop.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onSearchTextChanged() {
    final hasText = _searchCtrl.text.isNotEmpty;
    if (hasText != _hasSearchText) {
      setState(() => _hasSearchText = hasText);
    }
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoading = true);
    try {
      final fetch = widget.loader ?? ApiService.getProducts;
      final data = await fetch(
        category: _selectedCategory,
        search: _searchQuery.isEmpty ? null : _searchQuery,
      );
      if (mounted) {
        setState(() {
          _products = data;
          _isLoading = false;
        });
      }
    } catch (_) {
      var filtered = List<Map<String, dynamic>>.from(MockData.products);
      if (_selectedCategory != null) {
        filtered = filtered.where((p) => p['category'] == _selectedCategory).toList();
      }
      if (_searchQuery.isNotEmpty) {
        filtered = filtered
            .where((p) => p['name']
                .toString()
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()))
            .toList();
      }
      if (mounted) {
        setState(() {
          _products = filtered;
          _isLoading = false;
        });
      }
    }
  }

  void _applySearch([String? raw]) {
    FocusScope.of(context).unfocus();
    setState(() => _searchQuery = (raw ?? _searchCtrl.text).trim());
    _fetchProducts();
  }

  void _clearSearch() {
    _searchCtrl.clear();
    if (_searchQuery.isNotEmpty) {
      setState(() => _searchQuery = '');
      _fetchProducts();
    }
  }

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _selectedCategory = null;
      _selectedCampus = null;
      _priceRange = 'all';
      _selectedCondition = null;
      _searchQuery = '';
      _sortBy = 'newest';
      _wishlistOnly = false;
    });
    _fetchProducts();
  }

  List<Map<String, dynamic>> _displayedProducts(Set<String> wishlistIds) {
    var list = List<Map<String, dynamic>>.from(_products);
    if (_selectedCampus != null && _selectedCampus!.isNotEmpty) {
      list = list
          .where((p) => (p['sellerCampus'] ?? '').toString() == _selectedCampus)
          .toList();
    }
    if (_selectedCondition != null && _selectedCondition!.isNotEmpty) {
      list = list
          .where((p) => (p['condition'] ?? '').toString() == _selectedCondition)
          .toList();
    }
    if (_priceRange != 'all') {
      list = list.where((p) {
        final price = (p['price'] as num?)?.toInt() ?? 0;
        return switch (_priceRange) {
          'under50' => price <= 50000,
          '50to150' => price > 50000 && price <= 150000,
          'over150' => price > 150000,
          _ => true,
        };
      }).toList();
    }
    if (_wishlistOnly) {
      list = list.where((p) => wishlistIds.contains(p['id'].toString())).toList();
    }
    switch (_sortBy) {
      case 'price_asc':
        list.sort((a, b) =>
            ((a['price'] as num?) ?? 0).compareTo((b['price'] as num?) ?? 0));
        break;
      case 'price_desc':
        list.sort((a, b) =>
            ((b['price'] as num?) ?? 0).compareTo((a['price'] as num?) ?? 0));
        break;
      case 'rating_desc':
        list.sort((a, b) =>
            ((b['rating'] as num?) ?? 0).compareTo((a['rating'] as num?) ?? 0));
        break;
      case 'newest':
      default:
        break;
    }
    return list;
  }

  void _scrollToCatalog() {
    final ctx = _catalogKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        220,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = watchStoreOrNull(context);
    final wishlistIds = store?.wishlistIds ?? const <String>{};
    final visibleProducts = _displayedProducts(wishlistIds);
    final hasActiveFilter = _searchQuery.isNotEmpty ||
        _selectedCategory != null ||
        _selectedCampus != null ||
        _priceRange != 'all' ||
        _selectedCondition != null ||
        _wishlistOnly ||
        _sortBy != 'newest';
    final showFlashSale = store != null &&
        !_isLoading &&
        !hasActiveFilter &&
        _products.length >= 5;
    final flashSaleProducts = showFlashSale
        ? _products.take(5).toList()
        : const <Map<String, dynamic>>[];
    if (showFlashSale) {
      store.registerFlashSalePricing(flashSaleProducts);
    }
    final flashSaleIds =
        flashSaleProducts.map((p) => p['id'].toString()).toSet();
    final catalogProducts = showFlashSale
        ? visibleProducts
            .where((p) => !flashSaleIds.contains(p['id'].toString()))
            .toList()
        : visibleProducts;
    final recommendations = _products
        .where((p) =>
            !flashSaleIds.contains(p['id'].toString()) &&
            ((p['rating'] as num?) ?? 0) >= 4.7)
        .take(5)
        .toList();
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final desktop = viewportWidth >= kDesktopBreakpoint;
    final gridCols = viewportWidth >= 1200
        ? 5
        : viewportWidth >= 900
            ? 4
            : viewportWidth >= 640
                ? 3
                : 2;
    final isNarrow = viewportWidth < 640;
    final gridAspectRatio = desktop
        ? 0.72
        : (viewportWidth < 430 ? 0.57 : 0.65);
    final hPad = math.max(desktop ? 24.0 : 16.0, (viewportWidth - 1200) / 2);

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const LoopKosHeader(currentRoute: '/home'),
        floatingActionButton: ValueListenableBuilder<bool>(
          valueListenable: _showScrollTop,
          builder: (context, visible, _) {
            if (!visible) return const SizedBox.shrink();
            return FloatingActionButton.small(
              heroTag: 'home_scroll_top',
              onPressed: () {
                if (_scrollCtrl.hasClients) {
                  _scrollCtrl.animateTo(
                    0,
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                  );
                }
              },
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              tooltip: 'Kembali ke atas',
              child: const Icon(Icons.arrow_upward_rounded, size: 20),
            );
          },
        ),
        body: RefreshIndicator(
          color: AppColors.primaryText,
          backgroundColor: AppColors.card,
          onRefresh: _fetchProducts,
          child: store == null
              ? SingleChildScrollView(
                  controller: _scrollCtrl,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    desktop ? 20 : 12,
                    hPad,
                    desktop ? 32 : 96,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHomeHeaderSection(
                        context: context,
                        store: store,
                        desktop: desktop,
                        isNarrow: isNarrow,
                        hasActiveFilter: hasActiveFilter,
                        visibleProducts: catalogProducts,
                        flashSaleProducts: flashSaleProducts,
                        recommendations: recommendations,
                      ),
                      if (_isLoading)
                        ...List.generate(
                          2,
                          (rowIndex) => _buildProductRow(
                            rowIndex: rowIndex,
                            gridCols: gridCols,
                            viewportWidth: viewportWidth,
                            hPad: hPad,
                            gridAspectRatio: gridAspectRatio,
                            visibleProducts: catalogProducts,
                          ),
                        )
                      else if (catalogProducts.isEmpty)
                        _buildEmptyProductsCard(hasActiveFilter)
                      else
                        ...List.generate(
                          (catalogProducts.length / gridCols).ceil(),
                          (rowIndex) => _buildProductRow(
                            rowIndex: rowIndex,
                            gridCols: gridCols,
                            viewportWidth: viewportWidth,
                            hPad: hPad,
                            gridAspectRatio: gridAspectRatio,
                            visibleProducts: catalogProducts,
                          ),
                        ),
                    ],
                  ),
                )
              : ListView.builder(
                  controller: _scrollCtrl,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    desktop ? 20 : 12,
                    hPad,
                    desktop ? 32 : 96,
                  ),
                  itemCount: 2 +
                      (_isLoading
                          ? 2
                          : catalogProducts.isEmpty
                              ? 1
                              : (catalogProducts.length / gridCols).ceil()),
                  itemBuilder: (context, itemIndex) {
                    if (itemIndex == 0) {
                      return _buildHomeHeaderSection(
                        context: context,
                        store: store,
                        desktop: desktop,
                        isNarrow: isNarrow,
                        hasActiveFilter: hasActiveFilter,
                        visibleProducts: catalogProducts,
                        flashSaleProducts: flashSaleProducts,
                        recommendations: recommendations,
                      );
                    }

                    final rowCount = _isLoading
                        ? 2
                        : catalogProducts.isEmpty
                            ? 1
                            : (catalogProducts.length / gridCols).ceil();

                    if (itemIndex == rowCount + 1) {
                      return _buildHomeFooter(context);
                    }

                    if (!_isLoading && catalogProducts.isEmpty) {
                      return _buildEmptyProductsCard(hasActiveFilter);
                    }

                    return _buildProductRow(
                      rowIndex: itemIndex - 1,
                      gridCols: gridCols,
                      viewportWidth: viewportWidth,
                      hPad: hPad,
                      gridAspectRatio: gridAspectRatio,
                      visibleProducts: catalogProducts,
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildEmptyProductsCard(bool hasActiveFilter) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: hasActiveFilter
          ? EmptyStateView(
              icon: Icons.search_off_rounded,
              title: 'Barang tidak ditemukan',
              subtitle: 'Coba kata kunci lain atau reset filter yang aktif.',
              actionLabel: 'Reset Filter',
              onAction: _resetFilters,
            )
          : EmptyStateView(
              icon: Icons.inventory_2_outlined,
              title: 'Belum ada produk',
              subtitle: 'Jadilah yang pertama jual barang kos di LoopKos.',
              actionLabel: 'Mulai Jualan',
              onAction: () => MainShell.switchTab(context, 2),
            ),
    );
  }

  Widget _buildProductRow({
    required int rowIndex,
    required int gridCols,
    required double viewportWidth,
    required double hPad,
    required double gridAspectRatio,
    required List<Map<String, dynamic>> visibleProducts,
  }) {
    final start = rowIndex * gridCols;
    final contentWidth = math.min(viewportWidth - (hPad * 2), 1200.0);
    final cardWidth = (contentWidth - (12.0 * (gridCols - 1))) / gridCols;
    final cardHeight = cardWidth / gridAspectRatio;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SizedBox(
        height: cardHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int col = 0; col < gridCols; col++) ...[
              if (col > 0) const SizedBox(width: 12),
              Expanded(
                child: _isLoading
                    ? const _ProductShimmerCard()
                    : (start + col) < visibleProducts.length
                        ? RepaintBoundary(
                            child: _ProductGridCard(
                              product: visibleProducts[start + col],
                            ),
                          )
                        : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHomeFooter(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        Divider(color: AppColors.border),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 24,
                runSpacing: 16,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LoopKos · Ekonomi Sirkular Kampus',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Platform C2C Marketplace barang kos preloved mahasiswa. Dilindungi enkripsi HTTPS/SSL & kepatuhan UU PDP No. 27/2022.',
                          style: TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/help'),
                        icon: const Icon(Icons.help_outline_rounded, size: 16),
                        label: const Text('FAQ & Bantuan'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/help'),
                        icon: const Icon(Icons.shield_outlined, size: 16),
                        label: const Text('Privasi & Retur'),
                      ),
                      if (watchAuthOrNull(context)?.user?.isAdmin == true)
                        OutlinedButton.icon(
                          onPressed: () =>
                              Navigator.of(context).pushNamed('/admin'),
                          icon: const Icon(
                            Icons.admin_panel_settings_outlined,
                            size: 16,
                          ),
                          label: const Text('Panel Admin'),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '© 2026 LoopKos · Pembayaran: QRIS / E-Wallet Sandbox · Virtual Account · COD · Pengiriman: Ambil di Kos Pemilik, GoSend / GrabExpress, Kurir Lokal',
                style: TextStyle(
                  color: AppColors.mutedForeground,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHomeHeaderSection({
    required BuildContext context,
    required EcommerceStoreProvider? store,
    required bool desktop,
    required bool isNarrow,
    required bool hasActiveFilter,
    required List<Map<String, dynamic>> visibleProducts,
    required List<Map<String, dynamic>> flashSaleProducts,
    required List<Map<String, dynamic>> recommendations,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
                  // Desktop Top Utility Strip (ala Shopee / Tokopedia)
                  if (desktop) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Wrap(
                            spacing: 14,
                            children: [
                              InkWell(
                                onTap: () => MainShell.switchTab(context, 2),
                                child: Text(
                                  'Mulai Berjualan',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => launchExternalUri(
                                  context,
                                  Uri.parse('https://instagram.com/loopkos.id'),
                                  external: true,
                                  failureMessage: 'Tidak dapat membuka Instagram.',
                                ),
                                child: Text(
                                  'Ikuti Kami: @loopkos.id',
                                  style: TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 14,
                            children: [
                              Text(
                                '🔒 HTTPS & UU PDP Terlindungi',
                                style: TextStyle(
                                  color: AppColors.priceGreen,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              InkWell(
                                onTap: _showCouponsModal,
                                child: Text(
                                  '🎟️ Voucher Saya',
                                  style: TextStyle(
                                    color: AppColors.warning,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () =>
                                    Navigator.of(context).pushNamed('/help'),
                                child: Text(
                                  'Bantuan & FAQ',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: AppColors.heroGradient,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primaryBright.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    _ImpactChip(
                                      icon: Icons.eco_outlined,
                                      label: '10k+ Barang Terselamatkan',
                                      color: AppColors.priceGreen,
                                    ),
                                    _ImpactChip(
                                      icon: Icons.school_outlined,
                                      label: '50+ Kampus',
                                      color: AppColors.primaryText,
                                    ),
                                    _ImpactChip(
                                      icon: Icons.verified_user_outlined,
                                      label: 'SSL & Retur Terlindungi',
                                      color: AppColors.warning,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Marketplace Preloved Mahasiswa #1',
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Hemat hingga 60% untuk perlengkapan kos layak pakai sekampus. Gunakan kode voucher IGLOOP10 atau MABA2026 saat checkout!',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () =>
                                      MainShell.switchTab(context, 1),
                                  icon: const Icon(Icons.layers_outlined,
                                      size: 18),
                                  label: const Text('Jelajahi Bundle Hemat 1-Klik'),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      MainShell.switchTab(context, 2),
                                  icon: const Icon(Icons.add_box_outlined,
                                      size: 18),
                                  label: const Text('Jual Barang / Isi Kamar Kos'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(48, 46),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    // Compact top greeting & impact strip (Mobile)
                    Text(
                      'Marketplace Preloved Mahasiswa',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _ImpactChip(
                          icon: Icons.eco_outlined,
                          label: '10k+ Barang Terselamatkan',
                          color: AppColors.priceGreen,
                        ),
                        _ImpactChip(
                          icon: Icons.school_outlined,
                          label: '50+ Kampus',
                          color: AppColors.primaryText,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                // Search bar
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.inputBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          textInputAction: TextInputAction.search,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                          ),
                          onSubmitted: _applySearch,
                          decoration: InputDecoration(
                            hintText: 'Cari barang kos kamu...',
                            hintStyle: TextStyle(color: AppColors.mutedForeground),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              color: AppColors.mutedForeground,
                              size: 20,
                            ),
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      if (_hasSearchText || _searchQuery.isNotEmpty)
                        IconButton(
                          onPressed: _clearSearch,
                          tooltip: 'Hapus pencarian',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: Icon(
                            Icons.close_rounded,
                            color: AppColors.mutedForeground,
                            size: 20,
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: ElevatedButton(
                          onPressed: () => _applySearch(),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(56, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Cari'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Trending Search Keywords (ala Shopee)
                if (store != null) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Text(
                          'Populer: ',
                          style: TextStyle(
                            color: AppColors.mutedForeground,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        ..._trendingKeywords.map(
                          (kw) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () {
                                _searchCtrl.text = kw;
                                _applySearch(kw);
                              },
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  kw,
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Compact dual quick-mode cards
                Row(
                  children: [
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        onTap: _scrollToCatalog,
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.grid_view_rounded,
                                size: 18,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Satuan',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Pilih per item',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        onTap: () => MainShell.switchTab(context, 1),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.layers_outlined,
                                size: 18,
                                color: AppColors.priceGreen,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Bundle Hemat',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Paket 1-klik',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Catalog Header (2 rows on mobile so title never gets crushed)
                Column(
                  key: _catalogKey,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'Hasil: "$_searchQuery"'
                                    : 'Produk Tersedia',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 18,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _isLoading
                                    ? 'Memuat katalog...'
                                    : '${visibleProducts.length} barang ditemukan',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.mutedForeground,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (!isNarrow) ...[
                          if (store != null) ...[
                            _campusPopupButton(),
                            const SizedBox(width: 6),
                          ],
                          _sortPopupButton(),
                          if (store != null) ...[
                            const SizedBox(width: 6),
                            _wishlistToggleButton(compact: true),
                          ],
                          const SizedBox(width: 8),
                        ],
                        ElevatedButton.icon(
                          onPressed: () => MainShell.switchTab(context, 2),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Jual'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(84, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                        ),
                      ],
                    ),
                    if (isNarrow) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            if (store != null) ...[
                              _campusPopupButton(),
                              const SizedBox(width: 8),
                            ],
                            _sortPopupButton(),
                            if (store != null) ...[
                              const SizedBox(width: 8),
                              _wishlistToggleButton(compact: false),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: _showCouponsModal,
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  height: 44,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.warning.withValues(
                                      alpha: 0.14,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.warning.withValues(
                                        alpha: 0.45,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.confirmation_number_outlined,
                                        size: 16,
                                        color: AppColors.warning,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'Voucher',
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),

                // Category filters
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _categoryChip(null, 'Semua', Icons.apps_rounded),
                      ...AppConstants.categories.map(
                        (cat) => _categoryChip(
                          cat['id'],
                          cat['name']!,
                          AppConstants.categoryIconData(cat['id']),
                        ),
                      ),
                    ],
                  ),
                ),
                if (store != null) ...[
                  const SizedBox(height: 8),
                  // Price Range & Condition Filter Bar (ala Tokopedia / Shopee)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _priceChip('all', 'Semua Harga'),
                        _priceChip('under50', '< Rp 50rb'),
                        _priceChip('50to150', 'Rp 50rb – 150rb'),
                        _priceChip('over150', '> Rp 150rb'),
                        const SizedBox(width: 6),
                        ...AppConstants.conditions.take(3).map(
                              (cond) => _conditionChip(cond),
                            ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Recently Viewed Strip (ala Tokopedia / Shopee Personalization)
                if (store != null &&
                    !_isLoading &&
                    !hasActiveFilter &&
                    store.recentlyViewed.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 16,
                        color: AppColors.primaryText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Terakhir Dilihat',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 84,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: store.recentlyViewed.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, idx) {
                        final rv = store.recentlyViewed[idx];
                        return SizedBox(
                          width: 205,
                          child: AppCard(
                            padding: const EdgeInsets.all(10),
                            onTap: () => Navigator.of(context).pushNamed(
                              '/product',
                              arguments: rv['id'].toString(),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  (rv['name'] ?? '').toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  AppConstants.formatRp(
                                    (rv['price'] as num?) ?? 0,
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
                  const SizedBox(height: 14),
                ],

                // Flash Sale Pindahan Kos with Shopee-style Visual Cards & Real Discounts
                if (store != null && flashSaleProducts.isNotEmpty) ...[
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    borderColor: const Color(0xFFEE4D2D).withValues(alpha: 0.45),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.bolt_rounded,
                                    color: Color(0xFFEE4D2D),
                                    size: 22,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'FLASH SALE',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFEE4D2D),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const _FlashSaleCountdown(),
                                ],
                              ),
                            ),
                            if (!isNarrow)
                              Text(
                                'Diskon Khusus Hari Ini',
                                style: TextStyle(
                                  color: const Color(0xFFEE4D2D)
                                      .withValues(alpha: 0.9),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 248,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: flashSaleProducts.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, idx) {
                              final p = flashSaleProducts[idx];
                              final pid = p['id'].toString();
                              final fsInfo = store.flashSaleInfoFor(pid);
                              final origPrice = fsInfo?.originalPrice ??
                                  ((p['price'] as num?)?.toInt() ?? 0);
                              final flashPrice =
                                  fsInfo?.flashPrice ?? origPrice;
                              final discPct = fsInfo?.discountPct ?? 20;
                              final stock = (p['stock'] as num?)?.toInt() ?? 1;
                              final imageUrls =
                                  List<String>.from(p['imageUrls'] ?? []);
                              final fallbackPhoto =
                                  _ProductGridCard.fallbackPhotoFor(
                                (p['name'] ?? '').toString(),
                                (p['category'] ?? '').toString(),
                              );
                              final displayImg = imageUrls.isNotEmpty
                                  ? imageUrls.first
                                  : fallbackPhoto;
                              final categoryIcon = AppConstants.categoryIconData(
                                p['category']?.toString(),
                              );

                              return SizedBox(
                                width: isNarrow ? 150 : 172,
                                child: Material(
                                  color: AppColors.surfaceElevated,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    side: BorderSide(color: AppColors.border),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () =>
                                        Navigator.of(context).pushNamed(
                                      '/product',
                                      arguments: pid,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        // Product Photo + Shopee-style badges
                                        SizedBox(
                                          height: 132,
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              Container(
                                                color: AppColors.card,
                                                child: displayImg != null
                                                    ? Image.network(
                                                        displayImg,
                                                        fit: BoxFit.cover,
                                                        cacheWidth: 280,
                                                        filterQuality:
                                                            FilterQuality.low,
                                                        errorBuilder: (_, _, _) =>
                                                            Center(
                                                          child: Icon(
                                                            categoryIcon,
                                                            size: 36,
                                                            color: AppColors
                                                                .primaryText,
                                                          ),
                                                        ),
                                                      )
                                                    : Center(
                                                        child: Icon(
                                                          categoryIcon,
                                                          size: 36,
                                                          color: AppColors
                                                              .primaryText,
                                                        ),
                                                      ),
                                              ),
                                              // Top-left KOS ORI badge
                                              Positioned(
                                                top: 6,
                                                left: 6,
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFD0011B),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                  ),
                                                  child: const Text(
                                                    'KOS ORI',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              // Top-right discount badge
                                              Positioned(
                                                top: 6,
                                                right: 6,
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 6,
                                                    vertical: 2.5,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFFFE97A),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                  ),
                                                  child: Text(
                                                    '⚡-$discPct%',
                                                    style: const TextStyle(
                                                      color: Color(0xFFEE4D2D),
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              // Bottom-left PROMO XTRA tag
                                              Positioned(
                                                bottom: 6,
                                                left: 6,
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 5,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    gradient:
                                                        const LinearGradient(
                                                      colors: [
                                                        Color(0xFFFFB703),
                                                        Color(0xFFFB8500),
                                                      ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                  ),
                                                  child: const Text(
                                                    'PROMO XTRA',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 8.5,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Details: Name, Real Discount Price, Strikethrough Original, Flame Bar
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                              8,
                                              7,
                                              8,
                                              8,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  (p['name'] ?? '').toString(),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color:
                                                        AppColors.textPrimary,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      AppConstants.formatRp(
                                                        flashPrice,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: AppColors.isLight
                                                            ? const Color(
                                                                0xFFEE4D2D)
                                                            : const Color(
                                                                0xFFFF7A59),
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        fontSize: 14.5,
                                                      ),
                                                    ),
                                                    Text(
                                                      AppConstants.formatRp(
                                                        origPrice,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        color: AppColors
                                                            .mutedForeground,
                                                        fontSize: 10.5,
                                                        decoration:
                                                            TextDecoration
                                                                .lineThrough,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                // Shopee-style flame stock bar
                                                Container(
                                                  height: 19,
                                                  decoration: BoxDecoration(
                                                    gradient:
                                                        const LinearGradient(
                                                      colors: [
                                                        Color(0xFFEE4D2D),
                                                        Color(0xFFFF8C61),
                                                      ],
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            999),
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      const Icon(
                                                        Icons
                                                            .local_fire_department_rounded,
                                                        size: 13,
                                                        color:
                                                            Color(0xFFFFE97A),
                                                      ),
                                                      const SizedBox(width: 3),
                                                      Text(
                                                        stock <= 3
                                                            ? 'TERSISA $stock'
                                                            : 'STOK TERBATAS',
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 9.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          letterSpacing: 0.3,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Personalized Recommendations Carousel (Komponen #13)
                if (store != null &&
                    !_isLoading &&
                    !hasActiveFilter &&
                    recommendations.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: AppColors.primaryText,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Rekomendasi Untukmu',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 112,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recommendations.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, idx) {
                        final rec = recommendations[idx];
                        return SizedBox(
                          width: 220,
                          child: AppCard(
                            padding: const EdgeInsets.all(12),
                            onTap: () => Navigator.of(context).pushNamed(
                              '/product',
                              arguments: rec['id'].toString(),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      AppConstants.categoryIconData(
                                        rec['category']?.toString(),
                                      ),
                                      size: 16,
                                      color: AppColors.primaryText,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        (rec['name'] ?? '').toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  (rec['sellerCampus'] ?? rec['location'] ?? '')
                                      .toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.mutedForeground,
                                    fontSize: 11,
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppConstants.formatRp(
                                        (rec['price'] as num?) ?? 0,
                                      ),
                                      style: TextStyle(
                                        color: AppColors.priceGreen,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          size: 14,
                                          color: AppColors.warning,
                                        ),
                                        const SizedBox(width: 2),
                                        Text(
                                          '${rec['rating'] ?? 4.8}',
                                          style: TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

      ],
    );
  }

  Widget _campusPopupButton() {
    return PopupMenuButton<String>(
      tooltip: 'Filter Kampus',
      color: AppColors.card,
      initialValue: _selectedCampus ?? '',
      onSelected: (v) => setState(
        () => _selectedCampus = v.isEmpty ? null : v,
      ),
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: '',
          child: Text('Semua Kampus'),
        ),
        ...AppConstants.campusOptions.map(
          (c) => PopupMenuItem(value: c, child: Text(c)),
        ),
      ],
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: _selectedCampus != null
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _selectedCampus != null
                ? AppColors.primaryBright
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.school_outlined,
              size: 16,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: 5),
            Text(
              _selectedCampus == null ? 'Kampus' : 'Kampus ✓',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sortPopupButton() {
    return PopupMenuButton<String>(
      tooltip: 'Urutkan produk',
      color: AppColors.card,
      initialValue: _sortBy,
      onSelected: (v) => setState(() => _sortBy = v),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'newest', child: Text('Terbaru')),
        PopupMenuItem(value: 'price_asc', child: Text('Harga Termurah')),
        PopupMenuItem(value: 'price_desc', child: Text('Harga Termahal')),
        PopupMenuItem(value: 'rating_desc', child: Text('Rating Tertinggi')),
      ],
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: _sortBy != 'newest'
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _sortBy != 'newest'
                ? AppColors.primaryBright
                : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.sort_rounded,
              size: 17,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: 5),
            Text(
              'Urutkan',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wishlistToggleButton({required bool compact}) {
    if (compact) {
      return IconButton(
        onPressed: () => setState(() => _wishlistOnly = !_wishlistOnly),
        tooltip: 'Filter Wishlist',
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        style: IconButton.styleFrom(
          minimumSize: const Size(44, 44),
          backgroundColor: _wishlistOnly
              ? const Color(0x33F43F5E)
              : AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: _wishlistOnly
                  ? const Color(0xFFF43F5E)
                  : AppColors.border,
            ),
          ),
        ),
        icon: Icon(
          _wishlistOnly
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          size: 19,
          color: _wishlistOnly
              ? const Color(0xFFF43F5E)
              : AppColors.textSecondary,
        ),
      );
    }
    return InkWell(
      onTap: () => setState(() => _wishlistOnly = !_wishlistOnly),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: _wishlistOnly
              ? const Color(0x33F43F5E)
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _wishlistOnly ? const Color(0xFFF43F5E) : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _wishlistOnly
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              size: 16,
              color: _wishlistOnly
                  ? const Color(0xFFF43F5E)
                  : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              'Wishlist',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceChip(String id, String label) {
    final active = _priceRange == id;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        selected: active,
        onSelected: (_) => setState(() => _priceRange = id),
        label: Text(label),
        selectedColor: AppColors.primary.withValues(alpha: 0.2),
        backgroundColor: AppColors.surfaceElevated,
        side: BorderSide(
          color: active ? AppColors.primaryBright : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: active ? AppColors.primaryText : AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _conditionChip(String cond) {
    final active = _selectedCondition == cond;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        selected: active,
        onSelected: (_) =>
            setState(() => _selectedCondition = active ? null : cond),
        label: Text(cond),
        selectedColor: AppColors.success.withValues(alpha: 0.18),
        backgroundColor: AppColors.surfaceElevated,
        side: BorderSide(
          color: active ? AppColors.priceGreen : AppColors.border,
        ),
        labelStyle: TextStyle(
          color: active ? AppColors.priceGreen : AppColors.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _categoryChip(String? id, String label, IconData icon) {
    final selected = _selectedCategory == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.primary : AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(
            color: selected ? AppColors.primaryBright : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            setState(() {
              _selectedCategory = (id != null && _selectedCategory == id) ? null : id;
            });
            _fetchProducts();
          },
          borderRadius: BorderRadius.circular(999),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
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
}

class _FlashSaleCountdown extends StatefulWidget {
  const _FlashSaleCountdown();

  @override
  State<_FlashSaleCountdown> createState() => _FlashSaleCountdownState();
}

class _FlashSaleCountdownState extends State<_FlashSaleCountdown> {
  Timer? _timer;
  Duration _remaining = const Duration(hours: 2, minutes: 14, seconds: 38);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_remaining.inSeconds > 1) {
          _remaining -= const Duration(seconds: 1);
        } else {
          _remaining = const Duration(hours: 2, minutes: 59, seconds: 59);
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _box(String digits) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.isLight
            ? const Color(0xFF1E293B)
            : const Color(0xFFEE4D2D),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        digits,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 11.5,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _box(_remaining.inHours.toString().padLeft(2, '0')),
          const Text(
            ' : ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.warning,
            ),
          ),
          _box((_remaining.inMinutes % 60).toString().padLeft(2, '0')),
          const Text(
            ' : ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.warning,
            ),
          ),
          _box((_remaining.inSeconds % 60).toString().padLeft(2, '0')),
        ],
      ),
    );
  }
}

class _ImpactChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _ImpactChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductShimmerCard extends StatelessWidget {
  const _ProductShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ShimmerBox(radius: 0),
          ),
          Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(height: 14, width: 120, radius: 6),
                SizedBox(height: 6),
                ShimmerBox(height: 12, width: 85, radius: 6),
                SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerBox(height: 16, width: 76, radius: 6),
                    ShimmerBox(height: 36, width: 36, radius: 10),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  final Map<String, dynamic> product;
  const _ProductGridCard({required this.product});

  Future<void> _handleCartAction(
    BuildContext context, {
    required CartProvider cart,
    required bool inCart,
    required List<String> imageUrls,
    required String sellerName,
    required int price,
  }) async {
    if (inCart) {
      Navigator.of(context).pushNamed('/checkout');
      return;
    }

    final rawSellerName =
        (product['sellerName'] ?? product['seller']?['name'] ?? '').toString();
    final sellerId = CartProvider.resolveSellerId(
      sellerId: product['sellerId'] ?? product['seller']?['id'],
      sellerName: rawSellerName,
      itemId: product['id'],
    );
    final stock = (product['stock'] as num?)?.toInt() ?? 1;
    final item = CartItem(
      id: product['id'].toString(),
      name: (product['name'] ?? '').toString(),
      price: price,
      category: (product['category'] ?? 'lainnya').toString(),
      imageUrls: imageUrls,
      sellerId: sellerId,
      sellerName: sellerName,
      sellerPhone: product['sellerPhone']?.toString(),
      condition: (product['condition'] ?? 'Baik').toString(),
      location: (product['location'] ?? '').toString(),
      maxStock: stock > 0 ? stock : 1,
    );

    final store = readStoreOrNull(context);
    if (store == null && cart.hasDifferentSeller(item.sellerId)) {
      final currentSeller = cart.items.first.sellerName;
      final confirmed = await confirmReplaceCartDialog(
        context,
        currentSeller: currentSeller,
        newSeller: sellerName,
      );
      if (!confirmed || !context.mounted) return;
      cart.replaceWithItem(item);
    } else {
      cart.addItem(item);
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.priceGreen,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${product['name']} ditambahkan ke keranjang'),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final store = watchStoreOrNull(context);
    final productId = product['id'].toString();
    final isWishlisted = store?.isWishlisted(productId) ?? false;
    final inCart = cart.items.any((i) => i.id == productId);
    final imageUrls = List<String>.from(product['imageUrls'] ?? []);
    final fallbackPhoto = fallbackPhotoFor(
      (product['name'] ?? '').toString(),
      (product['category'] ?? '').toString(),
    );
    final displayImageUrl =
        imageUrls.isNotEmpty ? imageUrls.first : fallbackPhoto;
    final rating = (product['rating'] as num?)?.toDouble() ?? 4.8;
    final reviewsCount = (product['reviews'] as num?)?.toInt() ?? 12;
    final sellerName =
        (product['sellerName'] ?? product['seller']?['name'] ?? 'Penjual').toString();
    final location = (product['location'] ?? product['sellerCampus'] ?? '').toString();
    final stock = (product['stock'] as num?)?.toInt() ?? 1;
    final sellerLine = location.isNotEmpty
        ? '$sellerName · $location · Stok $stock'
        : '$sellerName · Stok $stock';
    final price = (product['price'] as num?)?.toInt() ?? 0;
    final categoryIcon = AppConstants.categoryIconData(product['category']?.toString());
    final condition = (product['condition'] ?? 'Baik').toString();

    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pushNamed(
          '/product',
          arguments: product['id'].toString(),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                color: AppColors.surfaceElevated,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (displayImageUrl != null)
                      Image.network(
                        displayImageUrl,
                        fit: BoxFit.cover,
                        cacheWidth: 280,
                        filterQuality: FilterQuality.low,
                        gaplessPlayback: true,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const ShimmerBox(radius: 0);
                        },
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(
                            categoryIcon,
                            size: 40,
                            color: AppColors.primaryText,
                          ),
                        ),
                      )
                    else
                      Center(
                        child: Icon(
                          categoryIcon,
                          size: 40,
                          color: AppColors.primaryText,
                        ),
                      ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.primaryBright.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          condition,
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    if (store != null)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: InkWell(
                          onTap: () => store.toggleWishlist(productId),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.background.withValues(alpha: 0.82),
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Icon(
                              isWishlisted
                                  ? Icons.favorite_rounded
                                  : Icons.favorite_border_rounded,
                              size: 16,
                              color: isWishlisted
                                  ? const Color(0xFFF43F5E)
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (product['name'] ?? '').toString(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    sellerLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 13,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          '${rating.toStringAsFixed(1)} · Terjual $reviewsCount',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Pickup Rp 0',
                          style: TextStyle(
                            color: AppColors.priceGreen,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'COD',
                          style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppConstants.formatRp(price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.priceGreen,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _handleCartAction(
                          context,
                          cart: cart,
                          inCart: inCart,
                          imageUrls: imageUrls,
                          sellerName: sellerName,
                          price: price,
                        ),
                        tooltip: inCart ? 'Lihat di keranjang' : 'Tambah ke keranjang',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          backgroundColor: inCart
                              ? AppColors.success.withValues(alpha: 0.18)
                              : AppColors.surfaceElevated,
                          foregroundColor:
                              inCart ? AppColors.priceGreen : AppColors.primaryText,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: inCart
                                  ? AppColors.success.withValues(alpha: 0.5)
                                  : AppColors.border,
                            ),
                          ),
                        ),
                        icon: Icon(
                          inCart
                              ? Icons.shopping_cart_checkout_rounded
                              : Icons.add_shopping_cart_rounded,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String? fallbackPhotoFor(String name, String category) {
    final lower = name.toLowerCase();
    if (lower.contains('kursi')) {
      return 'https://images.unsplash.com/photo-1580480055273-228ff5388ef8?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('lampu')) {
      return 'https://images.unsplash.com/photo-1507473885765-e6ed057f782c?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('dispenser')) {
      return 'https://images.unsplash.com/photo-1556911220-e15b29be8c8f?auto=format&fit=crop&w=600&q=80';
    }
    if (lower.contains('buku') || category == 'buku') {
      return 'https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c?auto=format&fit=crop&w=600&q=80';
    }
    return null;
  }
}
