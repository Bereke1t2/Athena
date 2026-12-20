import 'package:flutter/material.dart';

/// Reading surface themes for long-form paper reading.
enum ReaderThemeMode {
  light,
  sepia,
  slate,
  obsidian,
}

/// Color tokens tailored specifically for comfortable, fatigue-free long-form reading.
class ReaderTheme {
  const ReaderTheme({
    required this.background,
    required this.text,
    required this.border,
    required this.muted,
  });

  final Color background;
  final Color text;
  final Color border;
  final Color muted;

  static const light = ReaderTheme(
    background: Color(0xFFFBFBFB),
    text: Color(0xFF111827),
    border: Color(0xFFE5E7EB),
    muted: Color(0xFF6B7280),
  );

  static const sepia = ReaderTheme(
    background: Color(0xFFF4ECD8),
    text: Color(0xFF382C1E),
    border: Color(0xFFE2D6BC),
    muted: Color(0xFF7D6B56),
  );

  static const slate = ReaderTheme(
    background: Color(0xFF1E2430),
    text: Color(0xFFE2E8F0),
    border: Color(0xFF2E384D),
    muted: Color(0xFF94A3B8),
  );

  static const obsidian = ReaderTheme(
    background: Color(0xFF0D0F14),
    text: Color(0xFFF1F5F9),
    border: Color(0xFF1E2330),
    muted: Color(0xFF64748B),
  );

  static ReaderTheme of(ReaderThemeMode mode) {
    switch (mode) {
      case ReaderThemeMode.light:
        return light;
      case ReaderThemeMode.sepia:
        return sepia;
      case ReaderThemeMode.slate:
        return slate;
      case ReaderThemeMode.obsidian:
        return obsidian;
    }
  }
}
