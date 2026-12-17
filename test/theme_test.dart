import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tren/l10n/l10n.dart';
import 'package:tren/services/local_store.dart';
import 'package:tren/state/fit_state.dart';
import 'package:tren/theme/app_colors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Precision Athletic Slate light & dark theme accessibility', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
      setAppLanguage('en');
    });

    double lin(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    double lum(Color c) => 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    double contrast(Color a, Color b) {
      final la = lum(a), lb = lum(b);
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    double coolBias(Color c) => (c.b - c.r) * 255;

    test('light neutrals are cool athletic slate, not warm beige', () {
      for (final c in [GymColors.light.bg, GymColors.light.bgRaised2, GymColors.light.border]) {
        expect(coolBias(c), greaterThan(5), reason: 'expected cool slate tint on $c');
      }
    });

    test('every text colour on light passes WCAG AA/AAA', () {
      final bg = GymColors.light.bg;
      expect(contrast(bg, GymColors.light.text), greaterThan(7), reason: 'primary text AAA');
      expect(contrast(bg, GymColors.light.textSecondary), greaterThan(4.5), reason: 'secondary text AA');
      expect(contrast(bg, GymColors.light.textTertiary), greaterThan(3), reason: 'tertiary UI text');
    });

    test('light accent meets WCAG AA contrast', () {
      expect(contrast(GymColors.light.bg, GymColors.light.accent), greaterThanOrEqualTo(4.5));
    });

    test('dark and amoled text remain AAA/AA readable', () {
      for (final gc in [GymColors.dark, GymColors.amoled]) {
        expect(contrast(gc.bg, gc.text), greaterThan(7));
        expect(contrast(gc.bg, gc.textSecondary), greaterThan(4.5));
      }
    });

    test('primary action colour preserves >7:1 AAA contrast in dark, amoled, and light', () {
      expect(contrast(GymColors.dark.ember, GymColors.dark.onEmber), greaterThan(7));
      expect(contrast(GymColors.amoled.ember, GymColors.amoled.onEmber), greaterThan(7));
      expect(contrast(GymColors.light.ember, GymColors.light.onEmber), greaterThan(7));
    });
  });
}
