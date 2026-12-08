import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../screens/bundle_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/sell_room_screen.dart';
import '../screens/transactions_screen.dart';
import 'app_background.dart';
import 'ui_kit.dart';

class MainShell extends StatefulWidget {
  final int initialIndex;
  final List<Widget>? pages;

  const MainShell({
    super.key,
    this.initialIndex = 0,
    this.pages,
  });

  static final List<MainShellState> _mountedShells = [];

  static void switchTab(BuildContext context, int index) {
    final state = context.findAncestorStateOfType<MainShellState>();
    if (state != null && state.mounted) {
      state.setTab(index);
      return;
    }

    final currentNav = Navigator.maybeOf(context);
    MainShellState? rootShell;
    for (final shell in _mountedShells) {
      if (shell.mounted && Navigator.maybeOf(shell.context) == currentNav) {
        rootShell = shell;
        break;
      }
    }
    if (rootShell != null) {
      final targetRoute = ModalRoute.of(rootShell.context);
      rootShell.setTab(index);
      if (targetRoute != null) {
        Navigator.of(context).popUntil(
          (route) => route == targetRoute || route.isFirst,
        );
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      return;
    }

    const routes = ['/home', '/bundle', '/sell', '/transactions', '/profile'];
    final target = routes[index.clamp(0, routes.length - 1)];
    Navigator.of(context).pushNamedAndRemoveUntil(target, (r) => false);
  }

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  late int _currentIndex;
  late final Set<int> _visitedTabs;
  final Map<int, Widget> _cachedPages = {};

  static const int _defaultTabCount = 5;

  int get _tabCount => widget.pages?.length ?? _defaultTabCount;

  Widget _buildDefaultPage(int index) {
    return switch (index) {
      0 => const HomeScreen(),
      1 => const BundleScreen(),
      2 => const SellRoomScreen(),
      3 => const TransactionsScreen(),
      _ => const ProfileScreen(),
    };
  }

  List<Widget> _buildStackChildren() {
    if (widget.pages != null) return widget.pages!;
    return List<Widget>.generate(_defaultTabCount, (index) {
      if (!_visitedTabs.contains(index)) {
        return const SizedBox.shrink();
      }
      return _cachedPages.putIfAbsent(index, () => _buildDefaultPage(index));
    });
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _tabCount - 1);
    _visitedTabs = {_currentIndex};
    MainShell._mountedShells.add(this);
  }

  @override
  void dispose() {
    MainShell._mountedShells.remove(this);
    super.dispose();
  }

  void setTab(int index) {
    final clamped = index.clamp(0, _tabCount - 1);
    if (clamped == _currentIndex) return;
    setState(() {
      _currentIndex = clamped;
      _visitedTabs.add(clamped);
    });
  }

  @override
  Widget build(BuildContext context) {
    watchStoreOrNull(context);
    final pages = _buildStackChildren();
    final desktop = isDesktopViewport(context);
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: !desktop,
        body: IndexedStack(
          index: _currentIndex,
          children: pages,
        ),
        bottomNavigationBar: desktop
            ? null
            : _FloatingGlassNavBar(
                currentIndex: _currentIndex,
                onTap: setTab,
              ),
      ),
    );
  }
}

class _GlassNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _GlassNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class _FloatingGlassNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _FloatingGlassNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  static const _items = <_GlassNavItem>[
    _GlassNavItem(
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      label: 'Beranda',
    ),
    _GlassNavItem(
      icon: Icons.layers_outlined,
      selectedIcon: Icons.layers_rounded,
      label: 'Bundle',
    ),
    _GlassNavItem(
      icon: Icons.add_box_outlined,
      selectedIcon: Icons.add_box_rounded,
      label: 'Jual',
    ),
    _GlassNavItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      label: 'Transaksi',
    ),
    _GlassNavItem(
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      label: 'Profil',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isLight = AppColors.isLight;
    final barBorder = isLight
        ? Colors.white.withValues(alpha: 0.85)
        : Colors.white.withValues(alpha: 0.22);
    final pillBg = isLight
        ? const Color(0xB8FFFFFF)
        : Colors.white.withValues(alpha: 0.16);
    final activeColor = isLight ? const Color(0xFF0F172A) : Colors.white;
    final inactiveColor = isLight
        ? const Color(0xFF475569)
        : const Color(0xFFCBD5E1);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Container(
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: isLight
                    ? const Color(0x1A0F172A)
                    : const Color(0x55020617),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: isLight
                    ? Colors.white.withValues(alpha: 0.45)
                    : AppColors.primaryBright.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: RepaintBoundary(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: kIsWeb
                  ? _buildGlassSurface(
                      isLight: isLight,
                      barBorder: barBorder,
                      pillBg: pillBg,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                    )
                  : BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: _buildGlassSurface(
                        isLight: isLight,
                        barBorder: barBorder,
                        pillBg: pillBg,
                        activeColor: activeColor,
                        inactiveColor: inactiveColor,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassSurface({
    required bool isLight,
    required Color barBorder,
    required Color pillBg,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isLight
              ? const [
                  Color(0xD6FFFFFF),
                  Color(0xC2F1F5F9),
                ]
              : const [
                  Color(0xB81E293B),
                  Color(0xA80B1220),
                ],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: barBorder, width: 1.15),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / _items.length;
          return Stack(
            children: [
              // Smooth sliding liquid-glass active capsule
              AnimatedPositioned(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                left: currentIndex * slotWidth,
                top: 0,
                bottom: 0,
                width: slotWidth,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isLight
                          ? const [
                              Color(0x66C084FC),
                              Color(0x5538BDF8),
                              Color(0x66818CF8),
                            ]
                          : const [
                              Color(0x6660A5FA),
                              Color(0x55A78BFA),
                              Color(0x4438BDF8),
                            ],
                    ),
                  ),
                  padding: const EdgeInsets.all(1.3),
                  child: Container(
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
              // Interactive tab items
              Row(
                children: [
                  for (int i = 0; i < _items.length; i++)
                    Expanded(
                      child: _GlassNavButton(
                        item: _items[i],
                        selected: i == currentIndex,
                        activeColor: activeColor,
                        inactiveColor: inactiveColor,
                        onTap: () => onTap(i),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GlassNavButton extends StatelessWidget {
  final _GlassNavItem item;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _GlassNavButton({
    required this.item,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          splashColor: AppColors.primary.withValues(alpha: 0.12),
          highlightColor: Colors.transparent,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.08 : 1.0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      selected ? item.selectedIcon : item.icon,
                      size: 20,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: color,
                      letterSpacing: -0.1,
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
