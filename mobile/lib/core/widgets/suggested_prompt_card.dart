import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'ui/ui.dart';

/// Suggested quick action prompt card for the hero section.
class SuggestedPromptCard extends StatelessWidget {
  const SuggestedPromptCard({
    super.key,
    required this.actionLead,
    required this.targetTitle,
    this.onTap,
  });

  final String actionLead;
  final String targetTitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;

    return AthenaCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AthenaSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.description_outlined, size: 20, color: c.textSecondary),
          const SizedBox(height: AthenaSpace.md),
          RichText(
            text: TextSpan(
              style: t.bodySm.copyWith(color: c.textPrimary),
              children: [
                TextSpan(
                    text: '$actionLead ',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(
                  text: targetTitle.startsWith('"')
                      ? targetTitle
                      : '"$targetTitle"',
                  style: TextStyle(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
