import 'package:flutter/material.dart';

import '../ui/widgets/tavern_decorations.dart';

@immutable
class TavernColors extends ThemeExtension<TavernColors> {
  const TavernColors({
    required this.cardTop,
    required this.cardBottom,
    required this.cardActiveTop,
    required this.cardActiveBottom,
    required this.cardTopBevel,
    required this.cardShadow,
    required this.cardActiveShadow,
    required this.barrelSafe,
    required this.barrelSafeBg,
    required this.dangerBg,
    required this.accentSoft,
    required this.trackBackground,
    required this.trackBarrelZone,
    required this.drawerBackground,
    required this.keyBackground,
    required this.keySubtleBackground,
  });

  final Color cardTop;
  final Color cardBottom;
  final Color cardActiveTop;
  final Color cardActiveBottom;
  final Color cardTopBevel;
  final Color cardShadow;
  final Color cardActiveShadow;
  final Color barrelSafe;
  final Color barrelSafeBg;
  final Color dangerBg;
  final Color accentSoft;
  final Color trackBackground;
  final Color trackBarrelZone;
  final Color drawerBackground;
  final Color keyBackground;
  final Color keySubtleBackground;

  static const dark = TavernColors(
    cardTop: Color(0xFF32241A),
    cardBottom: Color(0xFF271C14),
    cardActiveTop: Color(0xFF433020),
    cardActiveBottom: Color(0xFF332317),
    cardTopBevel: Color(0x29FFE0AA),
    cardShadow: Color(0x9E000000),
    cardActiveShadow: Color(0xBA000000),
    barrelSafe: Color(0xFF6FBC84),
    barrelSafeBg: Color(0x2E6FBC84),
    dangerBg: Color(0x30E2634F),
    accentSoft: Color(0x2EE8BA62),
    trackBackground: Color(0xFF17100B),
    trackBarrelZone: Color(0x42E8BA62),
    drawerBackground: Color(0xFF1B130E),
    keyBackground: Color(0xFF2E2219),
    keySubtleBackground: Color(0xFF3A2B20),
  );

  static const light = TavernColors(
    cardTop: Color(0xFFFFFDF7),
    cardBottom: Color(0xFFF7EEDB),
    cardActiveTop: Color(0xFFFFFFFF),
    cardActiveBottom: Color(0xFFFDF5E4),
    cardTopBevel: Color(0xE6FFFFFF),
    cardShadow: Color(0x364A300C),
    cardActiveShadow: Color(0x4A4A300C),
    barrelSafe: Color(0xFF297443),
    barrelSafeBg: Color(0x24297443),
    dangerBg: Color(0x24B53626),
    accentSoft: Color(0x24A56A1A),
    trackBackground: Color(0xFFE0CEA8),
    trackBarrelZone: Color(0x40A56A1A),
    drawerBackground: Color(0xFFEBD6A1),
    keyBackground: Color(0xFFFFFCF3),
    keySubtleBackground: Color(0xFFE5CE92),
  );

  static TavernColors of(BuildContext context) {
    return Theme.of(context).extension<TavernColors>() ?? dark;
  }

  @override
  TavernColors copyWith({
    Color? cardTop,
    Color? cardBottom,
    Color? cardActiveTop,
    Color? cardActiveBottom,
    Color? cardTopBevel,
    Color? cardShadow,
    Color? cardActiveShadow,
    Color? barrelSafe,
    Color? barrelSafeBg,
    Color? dangerBg,
    Color? accentSoft,
    Color? trackBackground,
    Color? trackBarrelZone,
    Color? drawerBackground,
    Color? keyBackground,
    Color? keySubtleBackground,
  }) {
    return TavernColors(
      cardTop: cardTop ?? this.cardTop,
      cardBottom: cardBottom ?? this.cardBottom,
      cardActiveTop: cardActiveTop ?? this.cardActiveTop,
      cardActiveBottom: cardActiveBottom ?? this.cardActiveBottom,
      cardTopBevel: cardTopBevel ?? this.cardTopBevel,
      cardShadow: cardShadow ?? this.cardShadow,
      cardActiveShadow: cardActiveShadow ?? this.cardActiveShadow,
      barrelSafe: barrelSafe ?? this.barrelSafe,
      barrelSafeBg: barrelSafeBg ?? this.barrelSafeBg,
      dangerBg: dangerBg ?? this.dangerBg,
      accentSoft: accentSoft ?? this.accentSoft,
      trackBackground: trackBackground ?? this.trackBackground,
      trackBarrelZone: trackBarrelZone ?? this.trackBarrelZone,
      drawerBackground: drawerBackground ?? this.drawerBackground,
      keyBackground: keyBackground ?? this.keyBackground,
      keySubtleBackground: keySubtleBackground ?? this.keySubtleBackground,
    );
  }

  @override
  TavernColors lerp(ThemeExtension<TavernColors>? other, double t) {
    if (other is! TavernColors) return this;
    return TavernColors(
      cardTop: Color.lerp(cardTop, other.cardTop, t)!,
      cardBottom: Color.lerp(cardBottom, other.cardBottom, t)!,
      cardActiveTop: Color.lerp(cardActiveTop, other.cardActiveTop, t)!,
      cardActiveBottom:
          Color.lerp(cardActiveBottom, other.cardActiveBottom, t)!,
      cardTopBevel: Color.lerp(cardTopBevel, other.cardTopBevel, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      cardActiveShadow:
          Color.lerp(cardActiveShadow, other.cardActiveShadow, t)!,
      barrelSafe: Color.lerp(barrelSafe, other.barrelSafe, t)!,
      barrelSafeBg: Color.lerp(barrelSafeBg, other.barrelSafeBg, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      trackBackground: Color.lerp(trackBackground, other.trackBackground, t)!,
      trackBarrelZone: Color.lerp(trackBarrelZone, other.trackBarrelZone, t)!,
      drawerBackground:
          Color.lerp(drawerBackground, other.drawerBackground, t)!,
      keyBackground: Color.lerp(keyBackground, other.keyBackground, t)!,
      keySubtleBackground:
          Color.lerp(keySubtleBackground, other.keySubtleBackground, t)!,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static const TextStyle displayHeadingStyle = TextStyle(
    fontFamily: 'serif',
    fontWeight: FontWeight.w700,
    letterSpacing: 0.4,
  );

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: Color(0xFFE8BA62),
      onPrimary: Color(0xFF1B1209),
      secondary: Color(0xFFC89B4E),
      onSecondary: Color(0xFF1B1209),
      surface: Color(0xFF2D2017),
      onSurface: Color(0xFFF7ECDA),
      surfaceContainerHigh: Color(0xFF423123),
      surfaceContainerHighest: Color(0xFF4F3B2B),
      onSurfaceVariant: Color(0xFFC2AF95),
      error: Color(0xFFE2634F),
      onError: Color(0xFFFFF8F6),
      outline: Color(0xFF6B5038),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF130D09),
      extensions: const [TavernColors.dark],
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFFF7ECDA),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFF6B5038)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: Color(0xFFA56A1A),
      onPrimary: Color(0xFFFFFDF8),
      secondary: Color(0xFF8C5B19),
      onSecondary: Color(0xFFFFFDF8),
      surface: Color(0xFFFAF2E1),
      onSurface: Color(0xFF241912),
      surfaceContainerHigh: Color(0xFFEFE3C8),
      surfaceContainerHighest: Color(0xFFE4D3AE),
      onSurfaceVariant: Color(0xFF6E5434),
      error: Color(0xFFB53626),
      onError: Colors.white,
      outline: Color(0xFFB89A68),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFE9D186),
      extensions: const [TavernColors.light],
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF241912),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFB89A68)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class TavernBackdrop extends StatelessWidget {
  const TavernBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      painter: TavernTexturePainter(isDark: isDark),
      child: child,
    );
  }
}
