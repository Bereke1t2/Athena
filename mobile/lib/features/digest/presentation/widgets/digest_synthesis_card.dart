import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class DigestSynthesisCard extends StatelessWidget {
  const DigestSynthesisCard({
    super.key,
    required this.summary,
    required this.totalPapers,
    required this.topicSlugs,
  });

  final String summary;
  final int totalPapers;
  final List<String> topicSlugs;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return AthenaCard(
      padding: const EdgeInsets.all(AthenaSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('Athena AI · weekly research synthesis',
                      style: t.label)),
              const AthenaBadge(
                  label: 'GROUNDED', tone: AthenaBadgeTone.openAccess),
            ],
          ),
          const SizedBox(height: AthenaSpace.md),
          Text(summary, style: t.body),
          const SizedBox(height: AthenaSpace.md),
          Wrap(
            spacing: AthenaSpace.sm,
            runSpacing: AthenaSpace.sm,
            children: [
              AthenaBadge(label: '$totalPapers recent publications'),
              for (final slug in topicSlugs) AthenaBadge(label: '#$slug'),
            ],
          ),
        ],
      ),
    );
  }
}
