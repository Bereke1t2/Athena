import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

const _topics = <(String, String)>[
  ('All Papers', 'all'),
  ('AI & Tech', 'artificial-intelligence-applications'),
  ('Quantum', 'quantum-computing-algorithms-and-architecture'),
  ('Neuroscience', 'neural-and-behavioral-psychology-studies'),
  ('Biotechnology', 'biotechnology-and-related-fields'),
  ('Climate', 'climate-change-and-environmental-impact'),
];

class FeedTopicChips extends StatelessWidget {
  const FeedTopicChips(
      {super.key, required this.activeTopic, required this.onSelected});

  final String activeTopic;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.xl),
        itemCount: _topics.length,
        separatorBuilder: (_, __) => const SizedBox(width: AthenaSpace.sm),
        itemBuilder: (_, i) {
          final (label, slug) = _topics[i];
          return Center(
            child: AthenaChip(
              label: label,
              selected: activeTopic == slug,
              onTap: () => onSelected(slug),
            ),
          );
        },
      ),
    );
  }
}
