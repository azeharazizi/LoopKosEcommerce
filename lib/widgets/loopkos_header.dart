import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/cart_provider.dart';
import 'main_shell.dart';
import 'ui_kit.dart';

class LoopKosHeader extends StatelessWidget implements PreferredSizeWidget {
  final String currentRoute;
  final String? title;
  final bool showBack;

  const LoopKosHeader({
    super.key,
    this.currentRoute = '/home',
    this.title,
    this.showBack = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  void _showNotificationsSheet(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.notifications_active_outlined,
                color: AppColors.primaryBright, size: 22),
            SizedBox(width: 8),
            Text('Notifikasi LoopKos'),
          ],
        ),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0x2610B981),
                  child: Icon(Icons.local_offer_outlined,
                      color: AppColors.success, size: 18),
                ),
                title: Text(
                  'Voucher IGLOOP10 & MABA2026 Aktif!',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'Gunakan saat checkout untuk potongan hingga Rp 25.000.',
                  style: TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 12,
                  ),
                ),
              ),
              const Divider(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0x262563EB),
                  child: Icon(Icons.local_shipping_outlined,
                      color: AppColors.primaryBright, size: 18),
                ),
                title: Text(
                  'Pengiriman Sekampus & Resi Real-Time',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'Pantau status pesanan & nomor resi di tab Transaksi.',
                  style: TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 12,
                  ),
                ),
              ),
              const Divider(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0x26F59E0B),
                  child: Icon(Icons.eco_outlined,
                      color: AppColors.warning, size: 18),
                ),
                title: Text(
                  '18+ Barang Kos Preloved Siap Diangkut!',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  'Cek Flash Sale Pindahan Kos & Paket Bundle Hemat 1-Klik.',
                  style: TextStyle(
                    color: AppColors.mutedForeground,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  int _readCartCountSafely(BuildContext context) {
    try {
      return context.watch<CartProvider>().count;
    } on ProviderNotFoundException {
      return 0;
    }
  }

  Widget _desktopNavItem(
    BuildContext context, {
    required String label,
    required String route,
    required int? tabIndex,
    IconData? icon,
  }) {
    final active = currentRoute == route;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: TextButton.icon(
        onPressed: () {
          if (active) return;
          if (tabIndex != null) {
            MainShell.switchTab(context, tabIndex);
          } else {
            Navigator.of(context).pushNamed(route);
          }
        },
        icon: icon != null
            ? Icon(
                icon,
                size: 16,
                color: active ? AppColors.primaryText : AppColors.textSecondary,
              )
            : const SizedBox.shrink(),
        label: Text(
          label,
          style: TextStyle(
            color: active ? AppColors.primaryText : AppColors.textSecondary,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            fontSize: 13,
          ),
        ),
        style: TextButton.styleFrom(
          backgroundColor:
              active ? AppColors.primary.withValues(alpha: 0.16) : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    watchStoreOrNull(context);
    final auth = watchAuthOrNull(context);
    final isAdmin = auth?.user?.isAdmin ?? false;
    final isGuest = auth != null && auth.user == null;
    final cartCount = _readCartCountSafely(context);
    final topPadding = MediaQuery.of(context).padding.top;
    final hasTitle = title != null && title!.trim().isNotEmpty;
    final desktop = isDesktopViewport(context);

    final innerRow = Row(
      children: [
        if (showBack) ...[
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Kembali',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.textPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 22),
          ),
          const SizedBox(width: 4),
        ],
        if (desktop) ...[
          Semantics(
            container: true,
            label: 'LoopKos, Beranda',
            button: true,
            child: InkWell(
              onTap: () => MainShell.switchTab(context, 0),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: Image.asset(
                  'assets/images/loopkos_wordmark.png',
                  key: const ValueKey('header_wordmark_image'),
                  height: 28,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _desktopNavItem(
                    context,
                    label: 'Beranda',
                    route: '/home',
                    tabIndex: 0,
                    icon: Icons.home_outlined,
                  ),
                  _desktopNavItem(
                    context,
                    label: 'Bundle Hemat',
                    route: '/bundle',
                    tabIndex: 1,
                    icon: Icons.layers_outlined,
                  ),
                  _desktopNavItem(
                    context,
                    label: 'Jual Barang',
                    route: '/sell',
                    tabIndex: 2,
                    icon: Icons.add_box_outlined,
                  ),
                  _desktopNavItem(
                    context,
                    label: 'Transaksi',
                    route: '/transactions',
                    tabIndex: 3,
                    icon: Icons.receipt_long_outlined,
                  ),
                  _desktopNavItem(
                    context,
                    label: 'Profil',
                    route: '/profile',
                    tabIndex: 4,
                    icon: Icons.person_outline_rounded,
                  ),
                ],
              ),
            ),
          ),
          if (isAdmin)
            _desktopNavItem(
              context,
              label: 'Panel Admin',
              route: '/admin',
              tabIndex: null,
              icon: Icons.admin_panel_settings_outlined,
            ),
          _desktopNavItem(
            context,
            label: 'FAQ & Legal',
            route: '/help',
            tabIndex: null,
            icon: Icons.help_outline_rounded,
          ),
          if (isGuest) ...[
            const SizedBox(width: 6),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pushNamed('/login'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(80, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text('Masuk'),
            ),
          ],
          const SizedBox(width: 4),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: () => _showNotificationsSheet(context),
                tooltip: 'Notifikasi',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                style: IconButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.notifications_none_rounded, size: 22),
              ),
              Positioned(
                right: 9,
                top: 9,
                child: IgnorePointer(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.destructive,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ] else
          Expanded(
            child: hasTitle
                ? Text(
                    title!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(
                      container: true,
                      label: 'LoopKos, Beranda',
                      button: true,
                      child: InkWell(
                        onTap: () => MainShell.switchTab(context, 0),
                        borderRadius: BorderRadius.circular(8),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              widthFactor: 1,
                              child: Image.asset(
                                'assets/images/loopkos_wordmark.png',
                                key: const ValueKey('header_wordmark_image'),
                                height: 28,
                                fit: BoxFit.contain,
                                alignment: Alignment.centerLeft,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        if (!desktop && watchStoreOrNull(context) != null && !hasTitle)
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: () => _showNotificationsSheet(context),
                tooltip: 'Notifikasi',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: AppColors.textSecondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.notifications_none_rounded, size: 22),
              ),
              Positioned(
                right: 11,
                top: 11,
                child: IgnorePointer(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.destructive,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              onPressed: () {
                if (currentRoute == '/checkout') return;
                Navigator.of(context).pushNamed('/checkout');
              },
              tooltip: 'Keranjang',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: currentRoute == '/checkout'
                    ? AppColors.surfaceElevated
                    : Colors.transparent,
                foregroundColor: currentRoute == '/checkout'
                    ? AppColors.primaryText
                    : AppColors.textSecondary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.shopping_cart_outlined, size: 22),
            ),
            if (cartCount > 0)
              Positioned(
                right: 6,
                top: 6,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Text(
                      cartCount > 9 ? '9+' : '$cartCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );

    return Container(
      height: 64 + topPadding,
      padding: EdgeInsets.only(
        top: topPadding,
        left: desktop ? 24 : (showBack ? 4 : 16),
        right: desktop ? 24 : 8,
      ),
      decoration: BoxDecoration(
        color: AppColors.navBarBg,
        border: Border(bottom: BorderSide(color: AppColors.borderGlass)),
      ),
      child: desktop ? ResponsiveContainer(child: innerRow) : innerRow,
    );
  }
}
