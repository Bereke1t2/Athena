import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class AudioLengthPicker extends StatelessWidget {
  const AudioLengthPicker({
    super.key,
    required this.options,
    required this.selected,
    required this.stats,
    required this.credits,
    required this.onChanged,
  });

  final List<String> options;
  final String selected;
  final String stats;
  final int credits;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AthenaSegmented<String>(
          options: {for (final o in options) o: o},
          value: selected,
          onChanged: onChanged,
        ),
        const SizedBox(height: AthenaSpace.sm),
        Row(
          children: [
            Expanded(
              child: Text(stats,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.caption),
            ),
            const SizedBox(width: AthenaSpace.sm),
            AthenaBadge(
              label: '$credits ${credits == 1 ? "credit" : "credits"}',
              tone: AthenaBadgeTone.accent,
            ),
          ],
        ),
      ],
    );
  }
}
