import 'package:flutter/material.dart';

import '../../../../core/widgets/athena_branding.dart';
import '../../../../core/widgets/athena_top_bar.dart';

class ChatTopBar extends StatelessWidget implements PreferredSizeWidget {
  const ChatTopBar({super.key, required this.onNewSession});

  final VoidCallback onNewSession;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return AthenaTopBar(
      centerTitle: true,
      titleWidget: const AthenaEditorialBrandMark(
        title: 'ATHENA',
        emblemSize: 20,
        fontSize: 18,
      ),
      actions: [
        AthenaCircularIconButton(
          icon: Icons.refresh_rounded,
          tooltip: 'New Session',
          onPressed: onNewSession,
        ),
      ],
    );
  }
}
