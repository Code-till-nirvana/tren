import 'package:flutter/material.dart';

import 'tren_tokens.dart';

@immutable
class GymColors extends ThemeExtension<GymColors> {
  const GymColors({
    required this.pageBg,
    required this.bg,
    required this.bgRaised,
    required this.bgRaised2,
    required this.border,
    required this.navBg,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.ember,
    required this.emberDeep,
    required this.onEmber,
    required this.emberSoft,
    required this.emberShadow,
    required this.accent,
    required this.accentSoft,
    required this.brass,
    required this.sage,
    required this.sageSoft,
    required this.mutedFill,
    required this.heatEmpty,
    required this.info,
    required this.warn,
    required this.danger,
  });

  final Color pageBg;
  final Color bg;
  final Color bgRaised;
  final Color bgRaised2;
  final Color border;
  final Color navBg;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;
  final Color ember;
  final Color emberDeep;
  final Color onEmber;
  final Color emberSoft;
  final Color emberShadow;
  final Color accent;
  final Color accentSoft;
  final Color brass;
  final Color sage;
  final Color sageSoft;
  final Color mutedFill;
  final Color heatEmpty;
  final Color info;
  final Color warn;
  final Color danger;

  /// Precision Athletic Slate Dark: Obsidian Slate + Electric Lime primary + Cobalt accent.
  static const dark = GymColors(
    pageBg: TrenPrimitives.slate950,
    bg: TrenPrimitives.slate900,
    bgRaised: TrenPrimitives.slate850,
    bgRaised2: TrenPrimitives.slate800,
    border: TrenPrimitives.slate700,
    navBg: Color(0xF50B121C),
    text: TrenPrimitives.ice50,
    textSecondary: TrenPrimitives.slate350,
    textTertiary: TrenPrimitives.slate450,
    ember: TrenPrimitives.lime400,
    emberDeep: TrenPrimitives.lime500,
    onEmber: TrenPrimitives.limeInk,
    emberSoft: Color(0x28C8F63B),
    emberShadow: Color(0x52C8F63B),
    accent: TrenPrimitives.cobalt400,
    accentSoft: Color(0x2857A8FF),
    brass: TrenPrimitives.lime500,
    sage: TrenPrimitives.emerald400,
    sageSoft: Color(0x2434D399),
    mutedFill: TrenPrimitives.slate800,
    heatEmpty: TrenPrimitives.slate850,
    info: TrenPrimitives.sky400,
    warn: TrenPrimitives.amber400,
    danger: TrenPrimitives.crimson400,
  );

  /// AMOLED True-Black variant keeping Electric Lime + Cobalt contrast.
  static const amoled = GymColors(
    pageBg: TrenPrimitives.slate980,
    bg: TrenPrimitives.slate980,
    bgRaised: Color(0xFF0E141D),
    bgRaised2: Color(0xFF16202E),
    border: Color(0xFF243144),
    navBg: Color(0xFA060A10),
    text: TrenPrimitives.ice50,
    textSecondary: TrenPrimitives.slate350,
    textTertiary: TrenPrimitives.slate450,
    ember: TrenPrimitives.lime400,
    emberDeep: TrenPrimitives.lime500,
    onEmber: TrenPrimitives.limeInk,
    emberSoft: Color(0x28C8F63B),
    emberShadow: Color(0x52C8F63B),
    accent: TrenPrimitives.cobalt400,
    accentSoft: Color(0x2857A8FF),
    brass: TrenPrimitives.lime500,
    sage: TrenPrimitives.emerald400,
    sageSoft: Color(0x2434D399),
    mutedFill: Color(0xFF16202E),
    heatEmpty: Color(0xFF0E141D),
    info: TrenPrimitives.sky400,
    warn: TrenPrimitives.amber400,
    danger: TrenPrimitives.crimson400,
  );

  /// Precision Athletic Slate Light: Crisp Chalk Slate + Deep Cobalt primary + Lime highlight.
  static const light = GymColors(
    pageBg: TrenPrimitives.slate100,
    bg: TrenPrimitives.slate50,
    bgRaised: TrenPrimitives.white,
    bgRaised2: TrenPrimitives.slate200,
    border: TrenPrimitives.slate300,
    navBg: Color(0xF8FFFFFF),
    text: TrenPrimitives.ink950,
    textSecondary: TrenPrimitives.slate600,
    textTertiary: TrenPrimitives.slate650,
    ember: TrenPrimitives.cobalt700,
    emberDeep: Color(0xFF17338D),
    onEmber: TrenPrimitives.white,
    emberSoft: Color(0x181E40AF),
    emberShadow: Color(0x261E40AF),
    accent: TrenPrimitives.cobalt600,
    accentSoft: Color(0x1A1D4ED8),
    brass: TrenPrimitives.lime700,
    sage: TrenPrimitives.emerald700,
    sageSoft: Color(0x1A15803D),
    mutedFill: TrenPrimitives.slate200,
    heatEmpty: TrenPrimitives.slate200,
    info: TrenPrimitives.sky700,
    warn: TrenPrimitives.amber700,
    danger: TrenPrimitives.crimson700,
  );

  @override
  GymColors copyWith({
    Color? pageBg,
    Color? bg,
    Color? bgRaised,
    Color? bgRaised2,
    Color? border,
    Color? navBg,
    Color? text,
    Color? textSecondary,
    Color? textTertiary,
    Color? ember,
    Color? emberDeep,
    Color? onEmber,
    Color? emberSoft,
    Color? emberShadow,
    Color? accent,
    Color? accentSoft,
    Color? brass,
    Color? sage,
    Color? sageSoft,
    Color? mutedFill,
    Color? heatEmpty,
    Color? info,
    Color? warn,
    Color? danger,
  }) {
    return GymColors(
      pageBg: pageBg ?? this.pageBg,
      bg: bg ?? this.bg,
      bgRaised: bgRaised ?? this.bgRaised,
      bgRaised2: bgRaised2 ?? this.bgRaised2,
      border: border ?? this.border,
      navBg: navBg ?? this.navBg,
      text: text ?? this.text,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      ember: ember ?? this.ember,
      emberDeep: emberDeep ?? this.emberDeep,
      onEmber: onEmber ?? this.onEmber,
      emberSoft: emberSoft ?? this.emberSoft,
      emberShadow: emberShadow ?? this.emberShadow,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      brass: brass ?? this.brass,
      sage: sage ?? this.sage,
      sageSoft: sageSoft ?? this.sageSoft,
      mutedFill: mutedFill ?? this.mutedFill,
      heatEmpty: heatEmpty ?? this.heatEmpty,
      info: info ?? this.info,
      warn: warn ?? this.warn,
      danger: danger ?? this.danger,
    );
  }

  @override
  GymColors lerp(GymColors? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return GymColors(
      pageBg: c(pageBg, other.pageBg),
      bg: c(bg, other.bg),
      bgRaised: c(bgRaised, other.bgRaised),
      bgRaised2: c(bgRaised2, other.bgRaised2),
      border: c(border, other.border),
      navBg: c(navBg, other.navBg),
      text: c(text, other.text),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      ember: c(ember, other.ember),
      emberDeep: c(emberDeep, other.emberDeep),
      onEmber: c(onEmber, other.onEmber),
      emberSoft: c(emberSoft, other.emberSoft),
      emberShadow: c(emberShadow, other.emberShadow),
      accent: c(accent, other.accent),
      accentSoft: c(accentSoft, other.accentSoft),
      brass: c(brass, other.brass),
      sage: c(sage, other.sage),
      sageSoft: c(sageSoft, other.sageSoft),
      mutedFill: c(mutedFill, other.mutedFill),
      heatEmpty: c(heatEmpty, other.heatEmpty),
      info: c(info, other.info),
      warn: c(warn, other.warn),
      danger: c(danger, other.danger),
    );
  }
}

extension GymColorsX on BuildContext {
  GymColors get gc => Theme.of(this).extension<GymColors>()!;
}
