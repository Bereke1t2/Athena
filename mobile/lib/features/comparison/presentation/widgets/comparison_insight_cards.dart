import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class ComparisonSynthesisCard extends StatelessWidget {
  const ComparisonSynthesisCard({
    super.key,
    required this.title,
    required this.summary,
  });

  final String title;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return AthenaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 18, color: c.aiViolet),
              const SizedBox(width: AthenaSpace.sm),
              Expanded(child: Text(title, style: t.label)),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          SelectableText(summary,
              style: t.body.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}

class ComparisonPointListCard extends StatelessWidget {
  const ComparisonPointListCard({
    super.key,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.points,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return AthenaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(width: AthenaSpace.sm),
              Expanded(child: Text(title, style: t.label)),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          for (final pt in points)
            Padding(
              padding: const EdgeInsets.only(bottom: AthenaSpace.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                        top: AthenaSpace.sm, right: AthenaSpace.sm),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                          color: iconColor, shape: BoxShape.circle),
                    ),
                  ),
                  Expanded(
                    child: SelectableText(pt,
                        style: t.bodySm.copyWith(color: c.textSecondary)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
