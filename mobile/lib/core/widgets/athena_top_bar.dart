import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_theme.dart';
import 'ui/athena_icon_button.dart';

bool _safeCanPop(BuildContext context) {
  try {
    return Navigator.of(context).canPop();
  } catch (_) {
    return false;
  }
}

void _safePop(BuildContext context) {
  try {
    if (context.canPop()) {
      context.pop();
      return;
    }
  } catch (_) {}
  try {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
  } catch (_) {}
  try {
    context.go('/');
  } catch (_) {}
}

/// Standardized circular outline action button matching the Resarc editorial design.
class AthenaCircularIconButton extends StatelessWidget {
  const AthenaCircularIconButton({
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
    return AthenaIconButton(
      icon: icon,
      onPressed: onPressed,
      tooltip: tooltip,
      size: size,
      iconSize: iconSize,
      iconColor: iconColor,
      borderColor: borderColor,
      backgroundColor: backgroundColor,
    );
  }
}

/// Universal top bar for Athena matching the Resarc editorial design system.
/// Implements [PreferredSizeWidget] so it can be plugged into [Scaffold.appBar]
/// or used directly as a header widget.
class AthenaTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AthenaTopBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.onLeadingTap,
    this.showLeading,
    this.isCloseButton = false,
    this.actions = const [],
    this.bottom,
    this.centerTitle = false,
  });

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final VoidCallback? onLeadingTap;
  final bool? showLeading;
  final bool isCloseButton;
  final List<Widget> actions;
  final PreferredSizeWidget? bottom;
  final bool centerTitle;

  @override
  Size get preferredSize => Size.fromHeight(56 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final shouldShowLeading = showLeading ?? (onLeadingTap != null || _safeCanPop(context));

    Widget? leadingWidget = leading;
    if (leadingWidget == null && shouldShowLeading) {
      leadingWidget = AthenaCircularIconButton(
        icon: isCloseButton ? Icons.close_rounded : Icons.arrow_back_rounded,
        tooltip: isCloseButton ? 'Close' : 'Back',
        onPressed: () {
          if (onLeadingTap != null) {
            onLeadingTap!();
          } else {
            _safePop(context);
          }
        },
      );
    }

    Widget? centerWidget = titleWidget;
    if (centerWidget == null && title != null) {
      centerWidget = Text(
        title!,
        style: context.athenaType.titleSm,
      );
    }

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      centerTitle: centerTitle,
      leading: leadingWidget != null
          ? Padding(
              padding: const EdgeInsets.only(left: 12),
              child: leadingWidget,
            )
          : null,
      leadingWidth: leadingWidget != null ? 52 : 0,
      title: centerWidget,
      actions: actions.isNotEmpty
          ? [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: actions,
                ),
              ),
            ]
          : null,
      bottom: bottom,
    );
  }
}
