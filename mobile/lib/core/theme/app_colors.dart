import 'package:flutter/material.dart';

import 'app_typography.dart';

/// Semantic color tokens for Athena's design system.
@immutable
class AthenaColors extends ThemeExtension<AthenaColors> {
  const AthenaColors({
    required this.canvas,
    required this.surfaceLowest,
    required this.surfaceBase,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSubtle,
    required this.onAccent,
    required this.overlay,
    required this.coral,
    required this.coralSubtle,
    required this.seminalAmber,
    required this.openAccessEmerald,
    required this.aiViolet,
    required this.audioIndigo,
    required this.codeViolet,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color canvas;
  final Color surfaceLowest;
  final Color surfaceBase;
  final Color surfaceRaised;
  final Color surfaceSunken;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSubtle;
  final Color onAccent;
  final Color overlay;
  final Color coral;
  final Color coralSubtle;
  final Color seminalAmber;
  final Color openAccessEmerald;
  final Color aiViolet;
  final Color audioIndigo;
  final Color codeViolet;
  final Color success;
  final Color warning;
  final Color danger;

  static const light = AthenaColors(
    canvas: Color(0xFFFBFBFB),
    surfaceLowest: Color(0xFFF3F4F6),
    surfaceBase: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF3F4F6),
    borderSubtle: Color(0xFFE5E7EB),
    borderStrong: Color(0xFFD1D5DB),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textMuted: Color(0xFF94A3B8),
    accent: Color(0xFFFF5238),
    accentSubtle: Color(0xFFFFF0ED),
    onAccent: Color(0xFFFFFFFF),
    overlay: Color(0xB3000000),
    coral: Color(0xFFFF5238),
    coralSubtle: Color(0xFFFFF0ED),
    seminalAmber: Color(0xFFD97706),
    openAccessEmerald: Color(0xFF059669),
    aiViolet: Color(0xFF7C3AED),
    audioIndigo: Color(0xFF4F46E5),
    codeViolet: Color(0xFF6D28D9),
    success: Color(0xFF059669),
    warning: Color(0xFFD97706),
    danger: Color(0xFFDC2626),
  );

  static const dark = AthenaColors(
    canvas: Color(0xFF0D0F14),
    surfaceLowest: Color(0xFF12151D),
    surfaceBase: Color(0xFF171B26),
    surfaceRaised: Color(0xFF1F2433),
    surfaceSunken: Color(0xFF0F1219),
    borderSubtle: Color(0xFF232938),
    borderStrong: Color(0xFF333C52),
    textPrimary: Color(0xFFF8FAFC),
    textSecondary: Color(0xFF94A3B8),
    textMuted: Color(0xFF64748B),
    accent: Color(0xFFFF5238),
    accentSubtle: Color(0xFF2A1614),
    onAccent: Color(0xFFFFFFFF),
    overlay: Color(0xCC000000),
    coral: Color(0xFFFF5238),
    coralSubtle: Color(0xFF2A1614),
    seminalAmber: Color(0xFFF59E0B),
    openAccessEmerald: Color(0xFF10B981),
    aiViolet: Color(0xFFA78BFA),
    audioIndigo: Color(0xFF818CF8),
    codeViolet: Color(0xFFA78BFA),
    success: Color(0xFF10B981),
    warning: Color(0xFFF59E0B),
    danger: Color(0xFFEF4444),
  );

  static AthenaColors of(bool isDark) => isDark ? dark : light;

  @override
  AthenaColors copyWith({
    Color? canvas,
    Color? surfaceLowest,
    Color? surfaceBase,
    Color? surfaceRaised,
    Color? surfaceSunken,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSubtle,
    Color? onAccent,
    Color? overlay,
    Color? coral,
    Color? coralSubtle,
    Color? seminalAmber,
    Color? openAccessEmerald,
    Color? aiViolet,
    Color? audioIndigo,
    Color? codeViolet,
    Color? success,
    Color? warning,
    Color? danger,
  }) {
    return AthenaColors(
      canvas: canvas ?? this.canvas,
      surfaceLowest: surfaceLowest ?? this.surfaceLowest,
      surfaceBase: surfaceBase ?? this.surfaceBase,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSubtle: accentSubtle ?? this.accentSubtle,
      onAccent: onAccent ?? this.onAccent,
      overlay: overlay ?? this.overlay,
      coral: coral ?? this.coral,
      coralSubtle: coralSubtle ?? this.coralSubtle,
      seminalAmber: seminalAmber ?? this.seminalAmber,
      openAccessEmerald: openAccessEmerald ?? this.openAccessEmerald,
      aiViolet: aiViolet ?? this.aiViolet,
      audioIndigo: audioIndigo ?? this.audioIndigo,
      codeViolet: codeViolet ?? this.codeViolet,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
    );
  }

  @override
  AthenaColors lerp(ThemeExtension<AthenaColors>? other, double t) {
    if (other is! AthenaColors) return this;
    return AthenaColors(
      canvas: Color.lerp(canvas, other.canvas, t) ?? canvas,
      surfaceLowest: Color.lerp(surfaceLowest, other.surfaceLowest, t) ?? surfaceLowest,
      surfaceBase: Color.lerp(surfaceBase, other.surfaceBase, t) ?? surfaceBase,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t) ?? surfaceRaised,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t) ?? surfaceSunken,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t) ?? borderSubtle,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t) ?? borderStrong,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textMuted: Color.lerp(textMuted, other.textMuted, t) ?? textMuted,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSubtle: Color.lerp(accentSubtle, other.accentSubtle, t) ?? accentSubtle,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
      overlay: Color.lerp(overlay, other.overlay, t) ?? overlay,
      coral: Color.lerp(coral, other.coral, t) ?? coral,
      coralSubtle: Color.lerp(coralSubtle, other.coralSubtle, t) ?? coralSubtle,
      seminalAmber: Color.lerp(seminalAmber, other.seminalAmber, t) ?? seminalAmber,
      openAccessEmerald: Color.lerp(openAccessEmerald, other.openAccessEmerald, t) ?? openAccessEmerald,
      aiViolet: Color.lerp(aiViolet, other.aiViolet, t) ?? aiViolet,
      audioIndigo: Color.lerp(audioIndigo, other.audioIndigo, t) ?? audioIndigo,
      codeViolet: Color.lerp(codeViolet, other.codeViolet, t) ?? codeViolet,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
    );
  }
}

/// Neutral and hue ramp for fixed (non-themed) decorative colors.
abstract final class AthenaPalette {
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF000000);
  static const gray50 = Color(0xFFF9FAFB);
  static const gray100 = Color(0xFFF3F4F6);
  static const gray200 = Color(0xFFE5E7EB);
  static const gray300 = Color(0xFFD1D5DB);
  static const gray400 = Color(0xFF9CA3AF);
  static const gray500 = Color(0xFF6B7280);
  static const gray600 = Color(0xFF4B5563);
  static const gray700 = Color(0xFF374151);
  static const gray800 = Color(0xFF1F2937);
  static const gray900 = Color(0xFF111827);
  static const ink100 = Color(0xFF2F3544);
  static const ink200 = Color(0xFF262B38);
  static const ink300 = Color(0xFF1F2433);
  static const ink400 = Color(0xFF181B22);
  static const ink500 = Color(0xFF141416);
  static const ink600 = Color(0xFF0F1117);
  static const slate200 = Color(0xFFE2E8F0);
  static const slate300 = Color(0xFFCBD5E1);
  static const slate400 = Color(0xFF94A3B8);
  static const slate500 = Color(0xFF64748B);
  static const coral = Color(0xFFFF5238);
  static const coralSoft = Color(0xFFFF7675);
  static const peach = Color(0xFFE89A84);
  static const rose = Color(0xFFD66D75);
  static const red = Color(0xFFEF4444);
  static const amber = Color(0xFFF59E0B);
  static const yellow = Color(0xFFFEEA66);
  static const emerald = Color(0xFF10B981);
  static const mint = Color(0xFF55EFC4);
  static const blue = Color(0xFF3B82F6);
  static const blueSoft = Color(0xFF60A5FA);
  static const indigo = Color(0xFF6366F1);
  static const violet = Color(0xFF8B5CF6);
  static const violetSoft = Color(0xFFA78BFA);
  static const cyan = Color(0xFF06B6D4);
}

extension AthenaColorsX on BuildContext {
  AthenaColors get athenaColors =>
      Theme.of(this).extension<AthenaColors>() ??
      (Theme.of(this).brightness == Brightness.dark ? AthenaColors.dark : AthenaColors.light);

  AthenaType get athenaType => AthenaType.of(Theme.of(this).brightness);
}
