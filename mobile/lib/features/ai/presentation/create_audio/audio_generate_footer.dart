import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class AudioGenerateFooter extends StatelessWidget {
  const AudioGenerateFooter({
    super.key,
    required this.generating,
    required this.step,
    required this.credits,
    required this.onGenerate,
  });

  final bool generating;
  final String step;
  final int credits;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Column(
      children: [
        AthenaCard(
          padding: const EdgeInsets.all(AthenaSpace.md),
          radius: AthenaRadius.md,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AthenaBadge(label: 'Tip'),
              const SizedBox(width: AthenaSpace.sm),
              Expanded(
                child: Text(
                  'Batch multiple papers to synthesize a comparative literature review episode with citations.',
                  style: t.bodySm,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AthenaSpace.xl),
        AthenaButton(
          label: generating ? step : 'Synthesize audio brief',
          expand: true,
          loading: false,
          icon: generating ? Icons.hourglass_top_rounded : null,
          onPressed: generating ? null : onGenerate,
        ),
        const SizedBox(height: AthenaSpace.sm),
        Text('$credits generation credits remaining', style: t.caption),
      ],
    );
  }
}
