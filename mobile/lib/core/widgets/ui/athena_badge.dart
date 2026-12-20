import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

enum AthenaBadgeTone { neutral, accent, seminal, openAccess, ai, audio, code, danger }

class AthenaBadge extends StatelessWidget {
  const AthenaBadge({
    super.key,
    required this.label,
    this.tone = AthenaBadgeTone.neutral,
    this.icon,
  });

  final String label;
  final AthenaBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final fg = switch (tone) {
      AthenaBadgeTone.neutral => c.textSecondary,
      AthenaBadgeTone.accent => c.accent,
      AthenaBadgeTone.seminal => c.seminalAmber,
      AthenaBadgeTone.openAccess => c.openAccessEmerald,
      AthenaBadgeTone.ai => c.aiViolet,
      AthenaBadgeTone.audio => c.audioIndigo,
      AthenaBadgeTone.code => c.codeViolet,
      AthenaBadgeTone.danger => c.danger,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.sm, vertical: AthenaSpace.xs),
      decoration: BoxDecoration(
        color: tone == AthenaBadgeTone.neutral ? c.surfaceSunken : fg.withValues(alpha: 0.12),
        borderRadius: AthenaRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: AthenaSpace.xs),
          ],
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg, height: 1.2),
          ),
        ],
      ),
    );
  }
}
