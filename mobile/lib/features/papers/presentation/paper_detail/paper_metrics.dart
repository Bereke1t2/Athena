import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';

class PaperMetrics extends StatelessWidget {
  const PaperMetrics({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final s = paper.summary;
    final items = <(String, String)>[
      ('${s.citedByCount}', 'citations'),
      ('${paper.referenceCount}', 'references'),
      if (s.authorityScore > 0)
        (s.authorityScore.toStringAsFixed(1), 'authority'),
      (s.isOpenAccess ? 'Open Access' : 'Preprint', 'access tier'),
    ];
    return AthenaCard(
      padding: const EdgeInsets.symmetric(
          vertical: AthenaSpace.md, horizontal: AthenaSpace.lg),
      child: IntrinsicHeight(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                VerticalDivider(width: AthenaSpace.lg, color: c.borderSubtle),
              Flexible(
                  child: MetricStat(value: items[i].$1, label: items[i].$2)),
            ],
          ],
        ),
      ),
    );
  }
}
