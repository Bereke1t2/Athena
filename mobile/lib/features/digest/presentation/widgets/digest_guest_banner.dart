import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class DigestGuestBanner extends StatelessWidget {
  const DigestGuestBanner({super.key, required this.followedCount});

  final int followedCount;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    return AthenaCard(
      color: c.surfaceSunken,
      padding: const EdgeInsets.all(AthenaSpace.md),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, color: c.textSecondary, size: 20),
          const SizedBox(width: AthenaSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  followedCount > 0
                      ? 'Tailored Research Briefing'
                      : 'Trending Athena Briefing',
                  style: t.label,
                ),
                const SizedBox(height: AthenaSpace.xs),
                Text(
                  followedCount > 0
                      ? 'Personalized to $followedCount followed topics. Sign in to enable push alerts.'
                      : 'Follow topics to tailor weekly intelligence to your scientific focus.',
                  style: t.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AthenaSpace.sm),
          AthenaButton(
            label: 'Sign In',
            size: AthenaButtonSize.sm,
            variant: AthenaButtonVariant.secondary,
            onPressed: () => context.push('/login'),
          ),
        ],
      ),
    );
  }
}
