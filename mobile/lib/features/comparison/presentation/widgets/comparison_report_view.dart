import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/comparison_models.dart';
import 'comparison_insight_cards.dart';
import 'comparison_paper_card.dart';

class ComparisonReportView extends StatelessWidget {
  const ComparisonReportView({
    super.key,
    required this.report,
    required this.onRegenerate,
    required this.onRemove,
  });

  final ComparisonReport report;
  final VoidCallback onRegenerate;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AthenaSpace.lg, AthenaSpace.md, AthenaSpace.lg, AthenaSpace.xxl),
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: AthenaSpace.sm,
                runSpacing: AthenaSpace.sm,
                children: [
                  AthenaBadge(
                    label: '${report.papers.length} papers compared',
                    tone: AthenaBadgeTone.accent,
                  ),
                  AthenaBadge(
                    label: report.grounding == 'abstract+full_text'
                        ? 'Full Text Grounded'
                        : 'Abstract Grounded',
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 20),
              tooltip: 'Regenerate Analysis',
              onPressed: onRegenerate,
            ),
          ],
        ),
        const SizedBox(height: AthenaSpace.lg),
        ComparisonSynthesisCard(
          title: 'Comparative Executive Synthesis',
          summary: report.comparativeSummary,
        ),
        const SizedBox(height: AthenaSpace.lg),
        if (report.consensusPoints.isNotEmpty) ...[
          ComparisonPointListCard(
            title: 'Key Consensus & Shared Findings',
            icon: Icons.check_circle_outline_rounded,
            iconColor: c.success,
            points: report.consensusPoints,
          ),
          const SizedBox(height: AthenaSpace.lg),
        ],
        if (report.divergencePoints.isNotEmpty) ...[
          ComparisonPointListCard(
            title: 'Divergence & Conflicting Perspectives',
            icon: Icons.call_split_rounded,
            iconColor: c.warning,
            points: report.divergencePoints,
          ),
          const SizedBox(height: AthenaSpace.lg),
        ],
        const SectionHeader(title: 'Papers attribute matrix'),
        for (final item in report.papers) ...[
          ComparisonPaperCard(
            item: item,
            onRemove:
                report.papers.length > 2 ? () => onRemove(item.paperId) : null,
          ),
          const SizedBox(height: AthenaSpace.md),
        ],
      ],
    );
  }
}
