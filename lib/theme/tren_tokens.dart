import 'package:flutter/material.dart';

/// Three-layer TREN design tokens: Primitives -> Semantic -> Component.
/// Precision Athletic Slate & Electric Lime/Cobalt identity.
abstract final class TrenPrimitives {
  // Slate dark scale
  static const slate980 = Color(0xFF000000);
  static const slate950 = Color(0xFF080D14);
  static const slate900 = Color(0xFF0D141F);
  static const slate850 = Color(0xFF131D2B);
  static const slate800 = Color(0xFF1B2738);
  static const slate700 = Color(0xFF28374D);

  // Slate light scale (cool athletic chalk)
  static const slate50 = Color(0xFFF5F8FC);
  static const slate100 = Color(0xFFEAF0F7);
  static const slate200 = Color(0xFFDCE5F0);
  static const slate300 = Color(0xFFC7D3E3);
  static const white = Color(0xFFFFFFFF);

  // Text neutrals
  static const ice50 = Color(0xFFF4F7FB);
  static const slate350 = Color(0xFFA8B7CC);
  static const slate450 = Color(0xFF7D90AA);
  static const slate600 = Color(0xFF475569);
  static const slate650 = Color(0xFF5A687C);
  static const ink950 = Color(0xFF0D1520);

  // Electric Lime
  static const lime400 = Color(0xFFC8F63B);
  static const lime500 = Color(0xFFA3E635);
  static const lime700 = Color(0xFF4D7C0F);
  static const limeInk = Color(0xFF071006);

  // Electric Cobalt
  static const cobalt400 = Color(0xFF57A8FF);
  static const cobalt600 = Color(0xFF1D4ED8);
  static const cobalt700 = Color(0xFF1E40AF);

  // Status
  static const emerald400 = Color(0xFF34D399);
  static const emerald700 = Color(0xFF15803D);
  static const sky400 = Color(0xFF38BDF8);
  static const sky700 = Color(0xFF0369A1);
  static const amber400 = Color(0xFFFBBF24);
  static const amber700 = Color(0xFFB45309);
  static const crimson400 = Color(0xFFF87171);
  static const crimson700 = Color(0xFFDC2626);
}

abstract final class TrenSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 40;
}

abstract final class TrenRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double sheet = 26;
  static const double full = 100;
}

abstract final class TrenMotion {
  static const fast = Duration(milliseconds: 140);
  static const normal = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 360);
  static const easeOut = Cubic(0.22, 1, 0.36, 1);
  static const spring = Curves.easeOutBack;
}
