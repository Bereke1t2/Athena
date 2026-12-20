import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AthenaListTile extends StatelessWidget {
  const AthenaListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return InkWell(
      onTap: onTap,
      borderRadius: AthenaRadius.mdAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AthenaSpace.md, horizontal: AthenaSpace.xs),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: AthenaSpace.md)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: t.body.copyWith(fontWeight: FontWeight.w500)),
                  if (subtitle != null) Text(subtitle!, style: t.bodySm),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: AthenaSpace.md), trailing!],
          ],
        ),
      ),
    );
  }
}
