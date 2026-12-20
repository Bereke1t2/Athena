import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class FeedGreeting extends StatelessWidget {
  const FeedGreeting({super.key, required this.userName});

  final String userName;

  static String greetingFor(DateTime now) {
    if (now.hour < 12) return 'Good Morning';
    if (now.hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AthenaSpace.xl, AthenaSpace.lg, AthenaSpace.xl, AthenaSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${greetingFor(DateTime.now())}, $userName.', style: t.display),
          const SizedBox(height: AthenaSpace.xs),
          Text('What are we exploring today?',
              style: t.title.copyWith(color: t.muted)),
        ],
      ),
    );
  }
}
