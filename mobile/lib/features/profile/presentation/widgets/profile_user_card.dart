import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../../auth/domain/auth_models.dart';

class ProfileUserCard extends StatelessWidget {
  const ProfileUserCard({super.key, required this.user});

  final UserProfile? user;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    final u = user;

    return AthenaCard(
      padding: const EdgeInsets.all(AthenaSpace.xl),
      child: u != null
          ? Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: c.surfaceSunken,
                  child: Text(
                    u.displayName.isNotEmpty
                        ? u.displayName[0].toUpperCase()
                        : 'U',
                    style: t.title,
                  ),
                ),
                const SizedBox(width: AthenaSpace.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.displayName, style: t.titleSm),
                      const SizedBox(height: AthenaSpace.xs),
                      Text(u.email, style: t.bodySm),
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: c.surfaceSunken,
                      child: Icon(Icons.person_outline_rounded,
                          size: 24, color: c.textSecondary),
                    ),
                    const SizedBox(width: AthenaSpace.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Guest Researcher', style: t.titleSm),
                          const SizedBox(height: AthenaSpace.xs),
                          Text('Sign in to sync across devices',
                              style: t.caption),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AthenaSpace.lg),
                Row(
                  children: [
                    Expanded(
                      child: AthenaButton(
                          label: 'Sign In',
                          onPressed: () => context.push('/login')),
                    ),
                    const SizedBox(width: AthenaSpace.md),
                    Expanded(
                      child: AthenaButton(
                        label: 'Register',
                        variant: AthenaButtonVariant.secondary,
                        onPressed: () => context.push('/register'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
