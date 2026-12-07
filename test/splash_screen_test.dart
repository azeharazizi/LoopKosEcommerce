import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopkos_flutter/core/theme.dart';
import 'package:loopkos_flutter/main.dart';
import 'package:loopkos_flutter/screens/splash_screen.dart';

Widget wrapApp(Widget home, {MediaQueryData? mediaQuery}) {
  Widget app = MaterialApp(
    theme: AppTheme.darkTheme(),
    home: home,
  );
  if (mediaQuery != null) {
    app = MediaQuery(data: mediaQuery, child: app);
  }
  return app;
}

void main() {
  testWidgets('SplashScreen renders brand logo, LoopKos wordmark, and fits compact 320x568 viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrapApp(const SplashScreen()));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const ValueKey('splash_logo_image')), findsOneWidget);
    expect(find.text('Memuat LoopKos...'), findsOneWidget);
    expect(find.bySemanticsLabel('Logo LoopKos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SplashScreen respects disableAnimations and 200% text zoom without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      wrapApp(
        const SplashScreen(),
        mediaQuery: const MediaQueryData(
          size: Size(320, 568),
          disableAnimations: true,
          textScaler: TextScaler.linear(2.0),
        ),
      ),
    );

    final fade = tester.widget<FadeTransition>(find.byType(FadeTransition).first);
    expect(fade.opacity.value, 1.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AuthGate holds SplashScreen for minSplashDuration even when auth resolves immediately', (tester) async {
    await tester.pumpWidget(
      wrapApp(
        const AuthGate(
          minSplashDuration: Duration(milliseconds: 900),
          isLoadingOverride: false,
          unauthenticatedChild: Scaffold(body: Text('DEST_LOGIN')),
        ),
      ),
    );

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('DEST_LOGIN'), findsNothing);

    await tester.pump(const Duration(milliseconds: 850));
    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('DEST_LOGIN'), findsOneWidget);
  });

  testWidgets('AuthGate waits past minSplashDuration while auth is still loading and cancels timer cleanly on dispose', (tester) async {
    final loading = ValueNotifier<bool>(true);
    addTearDown(loading.dispose);

    await tester.pumpWidget(
      wrapApp(
        ValueListenableBuilder<bool>(
          valueListenable: loading,
          builder: (_, isLoading, _) => AuthGate(
            minSplashDuration: const Duration(milliseconds: 900),
            isLoadingOverride: isLoading,
            authenticatedChild: const Scaffold(body: Text('DEST_HOME')),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(SplashScreen), findsOneWidget);

    loading.value = false;
    await tester.pump();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('DEST_HOME'), findsOneWidget);

    // Verify early dispose leaves zero pending timers
    await tester.pumpWidget(
      wrapApp(
        const AuthGate(
          minSplashDuration: Duration(milliseconds: 900),
          isLoadingOverride: false,
          unauthenticatedChild: SizedBox.shrink(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
