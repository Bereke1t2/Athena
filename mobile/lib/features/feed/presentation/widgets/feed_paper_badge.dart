import 'package:flutter/material.dart';

import '../../../../core/widgets/ui/ui.dart';
import '../../domain/feed.dart';

Widget? feedPaperBadge({
  required FeedSection section,
  required FeedItem item,
  required int rank,
}) {
  switch (section) {
    case FeedSection.trending:
      return AthenaBadge(
        label: '#${rank + 1}',
        tone: rank < 3 ? AthenaBadgeTone.accent : AthenaBadgeTone.neutral,
      );
    case FeedSection.recommended:
      return AthenaBadge(
        label: item.reason.isNotEmpty ? item.reason : 'Recommended',
        icon: Icons.auto_awesome_rounded,
      );
    default:
      return null;
  }
}
