
import 'package:flutter_test/flutter_test.dart';
import 'package:loopkos_flutter/core/constants.dart';

void main() {
  test('AppConstants formats Rupiah and WhatsApp numbers correctly', () {
    expect(AppConstants.formatRp(250000), 'Rp 250.000');
    expect(
      AppConstants.formatPhoneForWa('0812-3456-7890'),
      '6281234567890',
    );
    expect(
      AppConstants.formatPhoneForWa('6281234567890'),
      '6281234567890',
    );
  });

  test('AppConstants maps category emojis and exposes 6 categories & 4 conditions', () {
    expect(AppConstants.categoryEmoji('furnitur'), '🛋️');
    expect(AppConstants.categoryEmoji('elektronik'), '⚡');
    expect(AppConstants.categoryEmoji('dapur'), '🍳');
    expect(AppConstants.categoryEmoji('bundle'), '📦');
    expect(AppConstants.categoryEmoji(null), '📦');

    expect(AppConstants.categories.length, 6);
    expect(AppConstants.conditions.length, 4);
  });
}
