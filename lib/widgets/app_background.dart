import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import 'ui_kit.dart';

class _AppBackgroundScope extends InheritedWidget {
  const _AppBackgroundScope({required super.child});

  static bool hasAncestor(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_AppBackgroundScope>() != null;
  }

  @override
  bool updateShouldNotify(covariant _AppBackgroundScope oldWidget) => false;
}

class AppBackground extends StatelessWidget {
  final Widget child;
  final bool forcePaint;

  const AppBackground({
    super.key,
    required this.child,
    this.forcePaint = false,
  });

  @override
  Widget build(BuildContext context) {
    watchStoreOrNull(context);
    if (!forcePaint && _AppBackgroundScope.hasAncestor(context)) {
      return child;
    }

    return _AppBackgroundScope(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(color: AppColors.background),
                  Image.asset(
                    'assets/images/app_bg.png',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    cacheWidth: kIsWeb ? 360 : null,
                    filterQuality: FilterQuality.low,
                  ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.45, 1.0],
                          colors: AppColors.isLight
                              ? [
                                  const Color(0xFFF8FAFC).withValues(alpha: 0.94),
                                  const Color(0xFFF1F5F9).withValues(alpha: 0.96),
                                  const Color(0xFFE2E8F0).withValues(alpha: 0.97),
                                ]
                              : [
                                  const Color(0xFF070B14).withValues(alpha: 0.86),
                                  const Color(0xFF0B1120).withValues(alpha: 0.90),
                                  const Color(0xFF060911).withValues(alpha: 0.94),
                                ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
