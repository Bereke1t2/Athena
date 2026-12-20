import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class ComparisonSelectableRow extends StatelessWidget {
  const ComparisonSelectableRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.only(bottom: AthenaSpace.sm),
      child: AthenaCard(
        onTap: onTap,
        radius: AthenaRadius.md,
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.md, vertical: AthenaSpace.sm),
        borderColor: selected ? c.accent : null,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.label),
                  if (subtitle.isNotEmpty) Text(subtitle, style: t.caption),
                ],
              ),
            ),
            const SizedBox(width: AthenaSpace.sm),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.add_circle_outline_rounded,
              color: selected ? c.accent : c.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
