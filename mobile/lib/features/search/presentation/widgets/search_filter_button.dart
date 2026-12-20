import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class SearchFilterButton extends StatelessWidget {
  const SearchFilterButton(
      {super.key, required this.activeCount, required this.onPressed});

  final int activeCount;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AthenaIconButton(
          icon: Icons.tune_rounded,
          tooltip: 'Filters',
          onPressed: onPressed,
          borderColor: activeCount > 0 ? c.accent : null,
          iconColor: activeCount > 0 ? c.accent : null,
        ),
        if (activeCount > 0)
          Positioned(
            right: 0,
            top: 0,
            child: IgnorePointer(
              child: AthenaBadge(
                  label: '$activeCount', tone: AthenaBadgeTone.accent),
            ),
          ),
      ],
    );
  }
}
