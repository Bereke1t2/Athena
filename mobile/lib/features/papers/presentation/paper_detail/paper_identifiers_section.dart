import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';
import 'paper_detail_actions.dart';

class PaperIdentifiersSection extends StatelessWidget {
  const PaperIdentifiersSection({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final doiUrl = paper.doi.isNotEmpty
        ? (paper.doi.startsWith('http')
            ? paper.doi
            : 'https://doi.org/${paper.doi}')
        : null;
    final arxivUrl = paper.arxivId.isNotEmpty
        ? 'https://arxiv.org/abs/${paper.arxivId}'
        : null;
    final rows = <(String, String, String?)>[
      (
        'Publication type',
        paper.summary.publicationType.replaceAll('_', ' '),
        null
      ),
      ('OA status', paper.summary.oaStatus.replaceAll('_', ' '), null),
      if (paper.doi.isNotEmpty) ('DOI', paper.doi, doiUrl),
      if (paper.arxivId.isNotEmpty) ('arXiv', paper.arxivId, arxivUrl),
      if (paper.language.isNotEmpty) ('Language', paper.language, null),
      if (paper.sources.isNotEmpty) ('Sources', paper.sources.join(', '), null),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Publication identifiers'),
        for (var i = 0; i < rows.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AthenaSpace.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 120, child: Text(rows[i].$1, style: t.caption)),
                Expanded(
                  child: rows[i].$3 != null
                      ? InkWell(
                          onTap: () => openPaperLink(context, rows[i].$3!),
                          child: Text(
                            rows[i].$2,
                            style: t.label.copyWith(
                              color: c.accent,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        )
                      : SelectableText(rows[i].$2, style: t.label),
                ),
              ],
            ),
          ),
          if (i < rows.length - 1) Divider(height: 1, color: c.borderSubtle),
        ],
      ],
    );
  }
}
