import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopkos_flutter/core/theme.dart';

void main() {
  testWidgets('AppTheme.darkTheme configures Material 3 dark midnight navy theme', (tester) async {
    final theme = AppTheme.darkTheme();

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.colorScheme.surface, AppColors.card);
  });
}