import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Shared surface for everything docked above the navigation bar so the
/// tray and the mini player look and space identically.
class AthenaDockSurface extends StatelessWidget {
  const AthenaDockSurface({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AthenaSpace.md, 0, AthenaSpace.md, AthenaSpace.sm),
      child: Material(
        color: c.surfaceBase,
        shape: RoundedRectangleBorder(
          borderRadius: AthenaRadius.lgAll,
          side: BorderSide(color: c.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? child : InkWell(onTap: onTap, child: child),
      ),
    );
  }
}

/// Vertical stack of docked surfaces; each surface owns its own gutter so
/// stacked items never overlap.
class AthenaDock extends StatelessWidget {
  const AthenaDock({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}
