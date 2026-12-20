import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AthenaChip extends StatelessWidget {
  const AthenaChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final fg = selected ? c.accent : c.textSecondary;
    return Material(
      color: selected ? c.accentSubtle : c.surfaceBase,
      shape: StadiumBorder(side: BorderSide(color: selected ? c.accent : c.borderSubtle)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.md, vertical: AthenaSpace.sm),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: AthenaSpace.xs),
              ],
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}
