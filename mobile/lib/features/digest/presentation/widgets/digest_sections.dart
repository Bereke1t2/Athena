import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/digest_models.dart';

class DigestSectionBlock extends StatelessWidget {
  const DigestSectionBlock({super.key, required this.section});

  final DigestSection section;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.only(bottom: AthenaSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(section.title, style: t.titleSm),
          if (section.description.isNotEmpty) ...[
            const SizedBox(height: AthenaSpace.xs),
            Text(section.description, style: t.bodySm),
          ],
          const SizedBox(height: AthenaSpace.md),
          for (final paper in section.papers)
            Padding(
              padding: const EdgeInsets.only(bottom: AthenaSpace.sm),
              child: AthenaCard(
                onTap: () => context.push('/papers/${paper.id}'),
                padding: const EdgeInsets.all(AthenaSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(paper.title,
                        style: t.body.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: AthenaSpace.sm),
                    Text(
                      [
                        _formatPublicationDate(paper.publishedOn, paper.year),
                        paper.venueName.isNotEmpty
                            ? paper.venueName
                            : 'Preprint',
                        '${paper.citedByCount} citations',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.caption,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _formatPublicationDate(DateTime? date, int year) {
  if (date == null) return '$year';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  final m = (date.month >= 1 && date.month <= 12) ? months[date.month - 1] : '';
  return '${date.day} $m ${date.year}';
}
