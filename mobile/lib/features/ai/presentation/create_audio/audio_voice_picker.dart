import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class AudioVoicePicker extends StatelessWidget {
  const AudioVoicePicker(
      {super.key, required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  static const _voices = [
    ('Mara', 'Executive · narrative'),
    ('Dae', 'Technical · rigorous'),
    ('Rio', 'Concise · rapid'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _voices.length; i++) ...[
            if (i > 0) const SizedBox(width: AthenaSpace.sm),
            Expanded(
              child: AthenaCard(
                onTap: () => onChanged(_voices[i].$1),
                padding: const EdgeInsets.symmetric(
                    horizontal: AthenaSpace.sm, vertical: AthenaSpace.md),
                radius: AthenaRadius.md,
                borderColor: selected == _voices[i].$1 ? c.accent : null,
                child: Column(
                  children: [
                    Icon(Icons.graphic_eq_rounded,
                        size: 20,
                        color: selected == _voices[i].$1
                            ? c.accent
                            : c.textSecondary),
                    const SizedBox(height: AthenaSpace.sm),
                    Text(_voices[i].$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.label),
                    const SizedBox(height: AthenaSpace.xs),
                    Text(_voices[i].$2,
                        textAlign: TextAlign.center, style: t.caption),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
