import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

const searchSourceLabels = {
  'arxiv': 'arXiv',
  'semanticscholar': 'Semantic Scholar',
  'openalex': 'OpenAlex',
  'crossref': 'Crossref',
  'europepmc': 'Europe PMC',
};

const _trendingTopics = [
  'Scaling Laws',
  'Diffusion Models',
  'Reasoning & LLMs',
  'Transformers',
  'Reinforcement Learning',
  'Mechanistic Interpretability',
];

class SearchIdleView extends StatelessWidget {
  const SearchIdleView({
    super.key,
    required this.history,
    required this.onQuery,
    required this.onRemoveHistory,
    required this.onClearHistory,
  });

  final List<String> history;
  final ValueChanged<String> onQuery;
  final ValueChanged<String> onRemoveHistory;
  final VoidCallback onClearHistory;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return ListView(
      padding: const EdgeInsets.all(AthenaSpace.xl),
      children: [
        if (history.isNotEmpty) ...[
          SectionHeader(
            title: 'RECENT SEARCHES',
            actionLabel: 'Clear all',
            onAction: onClearHistory,
          ),
          for (final q in history)
            AthenaListTile(
              title: q,
              leading:
                  Icon(Icons.history_rounded, size: 20, color: c.textSecondary),
              trailing: IconButton(
                icon: Icon(Icons.close, size: 18, color: c.textMuted),
                tooltip: 'Remove',
                onPressed: () => onRemoveHistory(q),
              ),
              onTap: () => onQuery(q),
            ),
          const SizedBox(height: AthenaSpace.xl),
        ],
        Icon(Icons.travel_explore_rounded, size: 32, color: c.textMuted),
        const SizedBox(height: AthenaSpace.md),
        Text('Search every source at once',
            textAlign: TextAlign.center, style: t.titleSm),
        const SizedBox(height: AthenaSpace.sm),
        Text(
          'One query fans out to arXiv, Semantic Scholar, OpenAlex, Crossref and Europe PMC, best matches first.',
          textAlign: TextAlign.center,
          style: t.bodySm,
        ),
        const SizedBox(height: AthenaSpace.lg),
        Wrap(
          spacing: AthenaSpace.sm,
          runSpacing: AthenaSpace.sm,
          alignment: WrapAlignment.center,
          children: [
            for (final label in searchSourceLabels.values)
              AthenaBadge(label: label),
          ],
        ),
        const SizedBox(height: AthenaSpace.xl),
        const SectionHeader(title: 'Trending topics'),
        Wrap(
          spacing: AthenaSpace.sm,
          runSpacing: AthenaSpace.sm,
          children: [
            for (final topic in _trendingTopics)
              AthenaChip(label: topic, onTap: () => onQuery(topic)),
          ],
        ),
      ],
    );
  }
}
