import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AthenaIconButton extends StatelessWidget {
  const AthenaIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.size = 40,
    this.iconSize = 20,
    this.iconColor,
    this.borderColor,
    this.backgroundColor,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final double iconSize;
  final Color? iconColor;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    Widget button = Material(
      color: backgroundColor ?? c.surfaceBase,
      shape: CircleBorder(side: BorderSide(color: borderColor ?? c.borderSubtle)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: iconSize, color: iconColor ?? c.textPrimary),
        ),
      ),
    );
    if (tooltip != null) button = Tooltip(message: tooltip!, child: button);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.xs),
      child: Center(child: button),
    );
  }
}
