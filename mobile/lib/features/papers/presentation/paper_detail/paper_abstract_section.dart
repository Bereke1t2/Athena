import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';

class PaperAbstractSection extends StatelessWidget {
  const PaperAbstractSection({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) {
    final text = paper.summary.abstract ?? '';
    if (text.isEmpty) return const SizedBox.shrink();
    final t = context.athenaType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Abstract'),
        SelectableText(text,
            style: t.body.copyWith(color: context.athenaColors.textSecondary)),
      ],
    );
  }
}
