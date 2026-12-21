import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

export 'app_colors.dart';
export 'app_radius.dart';
export 'app_spacing.dart';
export 'app_typography.dart';
export 'reader_theme.dart';

/// Theme tokens and palette matching the Resarc editorial research assistant aesthetic:
/// Vibrant coral accent (#FF5238), pristine off-white canvas (#FBFBFB),
/// crisp white cards (#FFFFFF) with delicate neutral borders (#E5E7EB),
/// deep obsidian dark mode, and jet black action buttons (#111827).
class AppTheme {
  static const seed = Color(0xFF111827);
  static const coral = Color(0xFFFF5238);

  static const deepDark = Color(0xFF101216);
  static const dotGridDark = Color(0xFF252936);

  static ThemeData light() => _base(Brightness.light);

  static ThemeData dark() => _base(Brightness.dark);

  static ThemeData _base(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final c = AthenaColors.of(isDark);
    final type = AthenaType.of(brightness);
    final textTheme = type.toTextTheme();
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accentSubtle,
      onPrimaryContainer: c.accent,
      secondary: c.accent,
      secondaryContainer: c.surfaceSunken,
      onSecondaryContainer: c.textPrimary,
      tertiary: c.accent,
      surface: c.surfaceBase,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerLowest: c.canvas,
      surfaceContainerLow: c.surfaceLowest,
      surfaceContainer: c.surfaceBase,
      surfaceContainerHigh: c.surfaceRaised,
      surfaceContainerHighest: c.surfaceRaised,
      outline: c.textMuted,
      outlineVariant: c.borderSubtle,
      error: c.danger,
    );

    final pillShape =
        RoundedRectangleBorder(borderRadius: AthenaRadius.pillAll);
    final inputBorder = OutlineInputBorder(
      borderRadius: AthenaRadius.mdAll,
      borderSide: BorderSide(color: c.borderSubtle),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: textTheme,
      extensions: [c],
      scaffoldBackgroundColor: c.canvas,
      dividerTheme:
          DividerThemeData(color: c.borderSubtle, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: c.canvas,
        foregroundColor: c.textPrimary,
        scrolledUnderElevation: 0,
        elevation: 0,
        titleTextStyle: type.titleSm,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: c.surfaceBase,
        shape: RoundedRectangleBorder(
          borderRadius: AthenaRadius.lgAll,
          side: BorderSide(color: c.borderSubtle),
        ),
        margin: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.lg, vertical: AthenaSpace.sm),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
              horizontal: AthenaSpace.xl, vertical: AthenaSpace.md),
          shape: pillShape,
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(
              horizontal: AthenaSpace.xl, vertical: AthenaSpace.md),
          shape: pillShape,
          side: BorderSide(color: c.borderStrong),
          foregroundColor: c.textPrimary,
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          shape: pillShape,
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: c.textPrimary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: AthenaRadius.mdAll,
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        filled: true,
        fillColor: c.surfaceBase,
        isDense: true,
        hintStyle: type.body.copyWith(color: c.textMuted),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.lg, vertical: AthenaSpace.md),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(c.surfaceBase),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(0),
        side: WidgetStatePropertyAll(BorderSide(color: c.borderSubtle)),
        shape: WidgetStatePropertyAll(pillShape),
        constraints: const BoxConstraints(minHeight: 48),
        textStyle: WidgetStatePropertyAll(type.body),
        hintStyle:
            WidgetStatePropertyAll(type.body.copyWith(color: c.textMuted)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          shape: WidgetStatePropertyAll(pillShape),
          side: WidgetStatePropertyAll(BorderSide(color: c.borderSubtle)),
          textStyle: WidgetStatePropertyAll(type.label),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: pillShape,
        side: BorderSide(color: c.borderSubtle),
        backgroundColor: c.surfaceBase,
        selectedColor: c.accentSubtle,
        labelStyle: type.label.copyWith(color: c.textSecondary),
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.sm, vertical: AthenaSpace.xs),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: c.surfaceBase,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.accentSubtle,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
              color: selected ? c.accent : c.textMuted, size: 24);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return type.caption.copyWith(
            color: selected ? c.accent : c.textMuted,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surfaceBase,
        indicatorColor: c.accentSubtle,
        selectedIconTheme: IconThemeData(color: c.accent),
        unselectedIconTheme: IconThemeData(color: c.textMuted),
        selectedLabelTextStyle: type.caption.copyWith(color: c.accent),
        unselectedLabelTextStyle: type.caption,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: c.textPrimary,
        unselectedLabelColor: c.textMuted,
        indicatorColor: c.accent,
        dividerColor: c.borderSubtle,
        labelStyle: type.label,
        unselectedLabelStyle: type.label,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceBase,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AthenaRadius.xl)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surfaceBase,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AthenaRadius.xlAll),
        titleTextStyle: type.title,
        contentTextStyle: type.body,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surfaceRaised,
        contentTextStyle: type.body.copyWith(fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: AthenaRadius.mdAll),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        textColor: c.textPrimary,
        titleTextStyle: type.body.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: type.bodySm,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.borderSubtle,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onAccent : c.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : c.surfaceSunken,
        ),
      ),
    );
  }

  /// Material defaults differ per brightness; resolve the matching TextTheme.
  static TextTheme themeText(Brightness brightness) =>
      AthenaType.of(brightness).toTextTheme();
}
