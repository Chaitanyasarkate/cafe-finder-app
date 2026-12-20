import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Custom semantic theme tokens for map surfaces, badges, and shimmer skeletons.
@immutable
class CafeThemeExtension extends ThemeExtension<CafeThemeExtension> {
  const CafeThemeExtension({
    required this.openBadgeBg,
    required this.openBadgeFg,
    required this.closedBadgeBg,
    required this.closedBadgeFg,
    required this.ratingStar,
    required this.mapBackground,
    required this.mapBlock,
    required this.mapPark,
    required this.mapWater,
    required this.mapRoadPrimary,
    required this.mapRoadSecondary,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.glassSurface,
  });

  final Color openBadgeBg;
  final Color openBadgeFg;
  final Color closedBadgeBg;
  final Color closedBadgeFg;
  final Color ratingStar;
  final Color mapBackground;
  final Color mapBlock;
  final Color mapPark;
  final Color mapWater;
  final Color mapRoadPrimary;
  final Color mapRoadSecondary;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color glassSurface;

  static const CafeThemeExtension light = CafeThemeExtension(
    openBadgeBg: AppColors.openLightBg,
    openBadgeFg: AppColors.openLightFg,
    closedBadgeBg: AppColors.closedLightBg,
    closedBadgeFg: AppColors.closedLightFg,
    ratingStar: AppColors.amberStar,
    mapBackground: Color(0xFFF3ECE1),
    mapBlock: Color(0xFFE8DEC9),
    mapPark: Color(0xFFD5E3D4),
    mapWater: Color(0xFFCDE0DF),
    mapRoadPrimary: Color(0xFFFFFBF5),
    mapRoadSecondary: Color(0xFFF8F2E8),
    shimmerBase: Color(0xFFE8DDD0),
    shimmerHighlight: Color(0xFFF9F4EC),
    glassSurface: Color(0xEBFFFBF5),
  );

  static const CafeThemeExtension dark = CafeThemeExtension(
    openBadgeBg: AppColors.openDarkBg,
    openBadgeFg: AppColors.openDarkFg,
    closedBadgeBg: AppColors.closedDarkBg,
    closedBadgeFg: AppColors.closedDarkFg,
    ratingStar: AppColors.amberStarDark,
    mapBackground: Color(0xFF1B1512),
    mapBlock: Color(0xFF261E19),
    mapPark: Color(0xFF1D2E24),
    mapWater: Color(0xFF1B2B2E),
    mapRoadPrimary: Color(0xFF3A2E27),
    mapRoadSecondary: Color(0xFF2D231E),
    shimmerBase: Color(0xFF2D231D),
    shimmerHighlight: Color(0xFF3F3129),
    glassSurface: Color(0xEB211915),
  );

  @override
  CafeThemeExtension copyWith({
    Color? openBadgeBg,
    Color? openBadgeFg,
    Color? closedBadgeBg,
    Color? closedBadgeFg,
    Color? ratingStar,
    Color? mapBackground,
    Color? mapBlock,
    Color? mapPark,
    Color? mapWater,
    Color? mapRoadPrimary,
    Color? mapRoadSecondary,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? glassSurface,
  }) {
    return CafeThemeExtension(
      openBadgeBg: openBadgeBg ?? this.openBadgeBg,
      openBadgeFg: openBadgeFg ?? this.openBadgeFg,
      closedBadgeBg: closedBadgeBg ?? this.closedBadgeBg,
      closedBadgeFg: closedBadgeFg ?? this.closedBadgeFg,
      ratingStar: ratingStar ?? this.ratingStar,
      mapBackground: mapBackground ?? this.mapBackground,
      mapBlock: mapBlock ?? this.mapBlock,
      mapPark: mapPark ?? this.mapPark,
      mapWater: mapWater ?? this.mapWater,
      mapRoadPrimary: mapRoadPrimary ?? this.mapRoadPrimary,
      mapRoadSecondary: mapRoadSecondary ?? this.mapRoadSecondary,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      glassSurface: glassSurface ?? this.glassSurface,
    );
  }

  @override
  CafeThemeExtension lerp(ThemeExtension<CafeThemeExtension>? other, double t) {
    if (other is! CafeThemeExtension) return this;
    return CafeThemeExtension(
      openBadgeBg: Color.lerp(openBadgeBg, other.openBadgeBg, t)!,
      openBadgeFg: Color.lerp(openBadgeFg, other.openBadgeFg, t)!,
      closedBadgeBg: Color.lerp(closedBadgeBg, other.closedBadgeBg, t)!,
      closedBadgeFg: Color.lerp(closedBadgeFg, other.closedBadgeFg, t)!,
      ratingStar: Color.lerp(ratingStar, other.ratingStar, t)!,
      mapBackground: Color.lerp(mapBackground, other.mapBackground, t)!,
      mapBlock: Color.lerp(mapBlock, other.mapBlock, t)!,
      mapPark: Color.lerp(mapPark, other.mapPark, t)!,
      mapWater: Color.lerp(mapWater, other.mapWater, t)!,
      mapRoadPrimary: Color.lerp(mapRoadPrimary, other.mapRoadPrimary, t)!,
      mapRoadSecondary: Color.lerp(mapRoadSecondary, other.mapRoadSecondary, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
      glassSurface: Color.lerp(glassSurface, other.glassSurface, t)!,
    );
  }
}

extension CafeThemeContext on BuildContext {
  CafeThemeExtension get cafeTheme =>
      Theme.of(this).extension<CafeThemeExtension>() ?? CafeThemeExtension.light;
}

abstract final class AppTheme {
  static ThemeData light() {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.espresso,
      onPrimary: AppColors.oatMilk,
      primaryContainer: AppColors.latteSand,
      onPrimaryContainer: AppColors.espressoDeep,
      secondary: AppColors.caramel,
      onSecondary: AppColors.oatMilk,
      secondaryContainer: AppColors.steamedFoam,
      onSecondaryContainer: AppColors.espresso,
      tertiary: AppColors.forestGreen,
      onTertiary: AppColors.oatMilk,
      tertiaryContainer: AppColors.openLightBg,
      onTertiaryContainer: AppColors.openLightFg,
      error: AppColors.closedLightFg,
      onError: AppColors.oatMilk,
      errorContainer: AppColors.closedLightBg,
      onErrorContainer: AppColors.closedLightFg,
      surface: AppColors.warmCream,
      onSurface: AppColors.espressoDeep,
      surfaceContainerLowest: AppColors.oatMilk,
      surfaceContainerLow: Color(0xFFF6EFE5),
      surfaceContainer: AppColors.steamedFoam,
      surfaceContainerHigh: AppColors.latteSand,
      surfaceContainerHighest: Color(0xFFDFCEB8),
      onSurfaceVariant: AppColors.roastedUmber,
      outline: AppColors.warmTaupe,
      outlineVariant: Color(0xFFE7DACA),
      shadow: Color(0x1F2D180F),
      scrim: Color(0x5215100D),
      inverseSurface: AppColors.espressoBean,
      onInverseSurface: AppColors.latteFoam,
      inversePrimary: AppColors.caramelLight,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      extension: CafeThemeExtension.light,
      overlayStyle: SystemUiOverlayStyle.dark,
    );
  }

  static ThemeData dark() {
    const ColorScheme colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.caramelLight,
      onPrimary: AppColors.espressoDeep,
      primaryContainer: Color(0xFF533324),
      onPrimaryContainer: AppColors.latteFoam,
      secondary: AppColors.caramel,
      onSecondary: AppColors.oatMilk,
      secondaryContainer: AppColors.mochaSurface,
      onSecondaryContainer: AppColors.latteFoam,
      tertiary: AppColors.sageGreen,
      onTertiary: Color(0xFF0E291B),
      tertiaryContainer: AppColors.openDarkBg,
      onTertiaryContainer: AppColors.openDarkFg,
      error: AppColors.closedDarkFg,
      onError: Color(0xFF42120B),
      errorContainer: AppColors.closedDarkBg,
      onErrorContainer: AppColors.closedDarkFg,
      surface: AppColors.darkRoast,
      onSurface: AppColors.latteFoam,
      surfaceContainerLowest: Color(0xFF100C0A),
      surfaceContainerLow: AppColors.espressoBean,
      surfaceContainer: AppColors.mochaSurface,
      surfaceContainerHigh: AppColors.cocoaElevated,
      surfaceContainerHighest: Color(0xFF44352D),
      onSurfaceVariant: AppColors.mutedCrema,
      outline: AppColors.mochaOutline,
      outlineVariant: Color(0xFF392D26),
      shadow: Color(0x66000000),
      scrim: Color(0x8A000000),
      inverseSurface: AppColors.warmCream,
      onInverseSurface: AppColors.espressoDeep,
      inversePrimary: AppColors.espresso,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      extension: CafeThemeExtension.dark,
      overlayStyle: SystemUiOverlayStyle.light,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required CafeThemeExtension extension,
    required SystemUiOverlayStyle overlayStyle,
  }) {
    final textTheme = AppTypography.buildTextTheme(colorScheme);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: textTheme,
      extensions: [extension],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlayStyle,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLowest,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        selectedColor: colorScheme.tertiary,
        labelStyle: textTheme.labelMedium,
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        foregroundColor: colorScheme.primary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.tertiary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
