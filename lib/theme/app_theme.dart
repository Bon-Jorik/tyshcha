import 'package:flutter/material.dart';

import '../ui/widgets/tavern_decorations.dart';

@immutable
class TavernColors extends ThemeExtension<TavernColors> {
  const TavernColors({
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.surfaceActive,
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

  final Color backgroundTop;
  final Color backgroundBottom;
  final Color surfaceActive;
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
    backgroundTop: Color(0xFF2B1E14),
    backgroundBottom: Color(0xFF17110D),
    surfaceActive: Color(0xFF34261A),
    barrelSafe: Color(0xFF68B07B),
    barrelSafeBg: Color(0x2968B07B),
    dangerBg: Color(0x2EDC5B47),
    accentSoft: Color(0x29E4B35A),
    trackBackground: Color(0xFF1C1410),
    trackBarrelZone: Color(0x38E4B35A),
    drawerBackground: Color(0xFF211813),
    keyBackground: Color(0xFF2E221A),
    keySubtleBackground: Color(0xFF3A2B21),
  );

  static const light = TavernColors(
    backgroundTop: Color(0xFFFAF2E1),
    backgroundBottom: Color(0xFFEFE1C6),
    surfaceActive: Color(0xFFFFF9EE),
    barrelSafe: Color(0xFF2E7D4A),
    barrelSafeBg: Color(0x212E7D4A),
    dangerBg: Color(0x21B83A2A),
    accentSoft: Color(0x24A96F1E),
    trackBackground: Color(0xFFE5D6B8),
    trackBarrelZone: Color(0x3DA96F1E),
    drawerBackground: Color(0xFFF7ECD8),
    keyBackground: Color(0xFFFFF9EE),
    keySubtleBackground: Color(0xFFEBDCC0),
  );

  static TavernColors of(BuildContext context) {
    return Theme.of(context).extension<TavernColors>() ?? dark;
  }

  @override
  TavernColors copyWith({
    Color? backgroundTop,
    Color? backgroundBottom,
    Color? surfaceActive,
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
      backgroundTop: backgroundTop ?? this.backgroundTop,
      backgroundBottom: backgroundBottom ?? this.backgroundBottom,
      surfaceActive: surfaceActive ?? this.surfaceActive,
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
      backgroundTop: Color.lerp(backgroundTop, other.backgroundTop, t)!,
      backgroundBottom:
          Color.lerp(backgroundBottom, other.backgroundBottom, t)!,
      surfaceActive: Color.lerp(surfaceActive, other.surfaceActive, t)!,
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
      primary: Color(0xFFE4B35A),
      onPrimary: Color(0xFF1B1209),
      secondary: Color(0xFFC89B4E),
      onSecondary: Color(0xFF1B1209),
      surface: Color(0xFF241B15),
      onSurface: Color(0xFFF5E9D4),
      surfaceContainerHigh: Color(0xFF30241C),
      surfaceContainerHighest: Color(0xFF3D2E23),
      onSurfaceVariant: Color(0xFFB6A38A),
      error: Color(0xFFDC5B47),
      onError: Color(0xFFFFF8F6),
      outline: Color(0xFF3E2E23),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF17110D),
      extensions: const [TavernColors.dark],
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFFF5E9D4),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFF3E2E23)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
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
      primary: Color(0xFFA96F1E),
      onPrimary: Color(0xFFFFFDF8),
      secondary: Color(0xFF8C5B19),
      onSecondary: Color(0xFFFFFDF8),
      surface: Color(0xFFFBF4E6),
      onSurface: Color(0xFF271C15),
      surfaceContainerHigh: Color(0xFFEFE3CB),
      surfaceContainerHighest: Color(0xFFE5D6B8),
      onSurfaceVariant: Color(0xFF76614A),
      error: Color(0xFFB83A2A),
      onError: Colors.white,
      outline: Color(0xFFD9C6A5),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF2E6D0),
      extensions: const [TavernColors.light],
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF271C15),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Color(0xFFD9C6A5)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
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
    final tavern = TavernColors.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -1.0),
          radius: 1.35,
          colors: [tavern.backgroundTop, tavern.backgroundBottom],
        ),
      ),
      child: CustomPaint(
        painter: TavernTexturePainter(
          isDark: theme.brightness == Brightness.dark,
          accentColor: theme.colorScheme.primary,
        ),
        child: child,
      ),
    );
  }
}
