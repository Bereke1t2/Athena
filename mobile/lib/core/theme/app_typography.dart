import 'package:flutter/material.dart';

/// Type scale. Nothing renders below 12.
@immutable
class AthenaType {
  const AthenaType._(this.color, this.muted);

  final Color color;
  final Color muted;

  factory AthenaType.of(Brightness brightness) => brightness == Brightness.dark
      ? const AthenaType._(Color(0xFFF8FAFC), Color(0xFF94A3B8))
      : const AthenaType._(Color(0xFF0F172A), Color(0xFF475569));

  TextStyle get display => TextStyle(fontSize: 32, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.6, color: color);
  TextStyle get headline => TextStyle(fontSize: 24, height: 1.25, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: color);
  TextStyle get title => TextStyle(fontSize: 20, height: 1.3, fontWeight: FontWeight.w600, letterSpacing: -0.2, color: color);
  TextStyle get titleSm => TextStyle(fontSize: 17, height: 1.35, fontWeight: FontWeight.w600, color: color);
  TextStyle get body => TextStyle(fontSize: 15, height: 1.5, fontWeight: FontWeight.w400, color: color);
  TextStyle get bodySm => TextStyle(fontSize: 13, height: 1.45, fontWeight: FontWeight.w400, color: muted);
  TextStyle get label => TextStyle(fontSize: 13, height: 1.3, fontWeight: FontWeight.w600, color: color);
  TextStyle get caption => TextStyle(fontSize: 12, height: 1.3, fontWeight: FontWeight.w500, color: muted);

  TextTheme toTextTheme() => TextTheme(
        displayLarge: display,
        displayMedium: display,
        displaySmall: headline,
        headlineLarge: headline,
        headlineMedium: headline,
        headlineSmall: title,
        titleLarge: title,
        titleMedium: titleSm,
        titleSmall: label,
        bodyLarge: body,
        bodyMedium: body.copyWith(fontSize: 14, height: 1.5),
        bodySmall: bodySm,
        labelLarge: label.copyWith(fontSize: 15),
        labelMedium: label,
        labelSmall: caption,
      );
}
