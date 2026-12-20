import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';

class PaperTopicsSection extends StatelessWidget {
  const PaperTopicsSection({super.key, required this.paper});

  final PaperDetail paper;

  @override
  Widget build(BuildContext context) {
    if (paper.topics.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Fields & topics'),
        Wrap(
          spacing: AthenaSpace.sm,
          runSpacing: AthenaSpace.sm,
          children: [
            for (final topic in paper.topics)
              AthenaChip(
                label: topic.name,
                icon: Icons.label_outline_rounded,
                onTap: () => context.push('/topics/${topic.slug}'),
              ),
          ],
        ),
      ],
    );
  }
}
