import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:loopkos_flutter/core/constants.dart';

void main() {
  test('AppConstants.formatRp formats zero, thousands, and millions', () {
    expect(AppConstants.formatRp(0), 'Rp 0');
    expect(AppConstants.formatRp(150000), 'Rp 150.000');
    expect(AppConstants.formatRp(1250000), 'Rp 1.250.000');
  });

  test('AppConstants.formatPhoneForWa normalizes Indonesian phone numbers', () {
    expect(AppConstants.formatPhoneForWa('0812 3456 7890'), '6281234567890');
    expect(AppConstants.formatPhoneForWa('+62 812-3456-7890'), '6281234567890');
    expect(AppConstants.formatPhoneForWa('81234567890'), '6281234567890');
  });

  test('AppConstants provides non-empty campus and bank options', () {
    expect(AppConstants.campusOptions, isNotEmpty);
    expect(AppConstants.bankOptions, isNotEmpty);
    expect(AppConstants.campusOptions, contains('Universitas Indonesia'));
    expect(AppConstants.bankOptions, contains('Bank Mandiri'));
  });

  test('AppConstants.categoryIconData and conditions are valid', () {
    expect(AppConstants.categoryIconData('furnitur'), Icons.chair_outlined);
    expect(AppConstants.categoryIconData('elektronik'), Icons.bolt_outlined);
    expect(AppConstants.categoryIconData(null), Icons.inventory_2_outlined);
    expect(AppConstants.conditions, contains('Seperti Baru'));
  });
}
