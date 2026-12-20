import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/paper.dart';

class AuthorProfileCard extends StatelessWidget {
  const AuthorProfileCard({
    super.key,
    required this.displayName,
    required this.author,
    required this.totalWorks,
    required this.isFollowing,
    required this.onToggleFollow,
  });

  final String displayName;
  final AuthorDetail? author;
  final int totalWorks;
  final bool isFollowing;
  final VoidCallback onToggleFollow;

  static String formatNumber(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}k';
    return count.toString();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final a = author;

    return AthenaCard(
      padding: const EdgeInsets.all(AthenaSpace.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: c.surfaceSunken,
                child: Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : 'A',
                  style: t.headline,
                ),
              ),
              const SizedBox(width: AthenaSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName, style: t.title),
                    if (a?.affiliations.isNotEmpty == true) ...[
                      const SizedBox(height: AthenaSpace.xs),
                      Text(a!.affiliations.join(' · '), style: t.bodySm),
                    ],
                    if (a?.orcid != null && a!.orcid!.isNotEmpty) ...[
                      const SizedBox(height: AthenaSpace.sm),
                      AthenaBadge(label: 'ORCID: ${a.orcid}'),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AthenaSpace.xl),
          AthenaButton(
            label: isFollowing ? 'Following' : 'Follow Author',
            icon: isFollowing ? Icons.check_rounded : Icons.add_rounded,
            variant: isFollowing
                ? AthenaButtonVariant.secondary
                : AthenaButtonVariant.primary,
            expand: true,
            onPressed: onToggleFollow,
          ),
          const SizedBox(height: AthenaSpace.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              MetricStat(
                  value: '${a?.paperCount ?? totalWorks}',
                  label: 'Publications'),
              MetricStat(
                  value: formatNumber(a?.citationCount ?? 0),
                  label: 'Citations'),
              if (a?.hIndex != null)
                MetricStat(value: '${a!.hIndex}', label: 'H-Index'),
            ],
          ),
        ],
      ),
    );
  }
}
