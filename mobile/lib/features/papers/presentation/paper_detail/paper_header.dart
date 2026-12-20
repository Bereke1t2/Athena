import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';

class PaperHeader extends StatelessWidget {
  const PaperHeader({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final s = paper.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(paper.title, style: t.headline),
        const SizedBox(height: AthenaSpace.md),
        Wrap(
          spacing: AthenaSpace.sm,
          runSpacing: AthenaSpace.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (s.isSeminal)
              const AthenaBadge(
                key: Key('detail-seminal-badge'),
                label: 'Seminal Work',
                tone: AthenaBadgeTone.seminal,
                icon: Icons.auto_awesome,
              ),
            AthenaBadge(
              label: s.venueName.isNotEmpty ? s.venueName : 'arXiv',
              tone: AthenaBadgeTone.accent,
            ),
            if (s.isOpenAccess)
              const AthenaBadge(
                  label: 'Open access', tone: AthenaBadgeTone.openAccess),
            Text(
              '${s.year > 0 ? s.year : "Recent"} · ${s.publicationType.replaceAll('_', ' ')}',
              style: t.caption,
            ),
          ],
        ),
      ],
    );
  }
}
