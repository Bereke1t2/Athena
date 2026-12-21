import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AthenaCard extends StatelessWidget {
  const AthenaCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AthenaSpace.lg),
    this.color,
    this.borderColor,
    this.radius = AthenaRadius.lg,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final shape = BorderRadius.circular(radius);
    return Material(
      color: color ?? c.surfaceBase,
      shape: RoundedRectangleBorder(
        borderRadius: shape,
        side: BorderSide(color: borderColor ?? c.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
