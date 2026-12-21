import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class ProfileSettingsTile extends StatelessWidget {
  const ProfileSettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final tone = destructive ? c.danger : c.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: AthenaSpace.sm),
      child: AthenaCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.md),
        child: AthenaListTile(
          leading: Icon(icon, size: 22, color: tone),
          title: title,
          subtitle: subtitle,
          trailing: trailing ??
              (onTap != null
                  ? Icon(Icons.chevron_right_rounded,
                      size: 20, color: c.textMuted)
                  : null),
        ),
      ),
    );
  }
}
