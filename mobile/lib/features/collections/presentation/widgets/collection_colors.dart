import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

const List<String> kCollectionColorPresets = [
  '#6366F1',
  '#EC4899',
  '#10B981',
  '#F59E0B',
  '#3B82F6',
  '#8B5CF6',
  '#EF4444',
  '#14B8A6',
];

Color parseCollectionColor(String hex) {
  try {
    return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
  } catch (_) {
    return AthenaPalette.indigo;
  }
}
