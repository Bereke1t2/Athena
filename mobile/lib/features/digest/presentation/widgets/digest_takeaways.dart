import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class DigestTakeaways extends StatelessWidget {
  const DigestTakeaways({super.key, required this.takeaways});

  final List<String> takeaways;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Key breakthroughs and takeaways'),
        for (var i = 0; i < takeaways.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AthenaSpace.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: AthenaSpace.xl,
                  child: Text('${i + 1}',
                      style: t.label.copyWith(color: c.textMuted)),
                ),
                Expanded(child: Text(takeaways[i], style: t.body)),
              ],
            ),
          ),
      ],
    );
  }
}
