import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

enum AthenaButtonVariant { primary, secondary, ghost, danger }

enum AthenaButtonSize { sm, md }

class AthenaButton extends StatelessWidget {
  const AthenaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AthenaButtonVariant.primary,
    this.size = AthenaButtonSize.md,
    this.icon,
    this.loading = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AthenaButtonVariant variant;
  final AthenaButtonSize size;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final sm = size == AthenaButtonSize.sm;
    final (bg, fg, border) = switch (variant) {
      AthenaButtonVariant.primary => (c.accent, c.onAccent, Colors.transparent),
      AthenaButtonVariant.secondary => (c.surfaceBase, c.textPrimary, c.borderStrong),
      AthenaButtonVariant.ghost => (Colors.transparent, c.textPrimary, Colors.transparent),
      AthenaButtonVariant.danger => (c.danger, AthenaPalette.white, Colors.transparent),
    };
    final style = ButtonStyle(
      elevation: const WidgetStatePropertyAll(0),
      minimumSize: WidgetStatePropertyAll(Size(0, sm ? 36 : 48)),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(
        horizontal: sm ? AthenaSpace.lg : AthenaSpace.xl,
        vertical: sm ? AthenaSpace.sm : AthenaSpace.md,
      )),
      backgroundColor: WidgetStatePropertyAll(bg),
      foregroundColor: WidgetStatePropertyAll(fg),
      side: WidgetStatePropertyAll(BorderSide(color: border)),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: AthenaRadius.pillAll)),
      textStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: sm ? 13 : 15, fontWeight: FontWeight.w600),
      ),
    );
    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: sm ? 16 : 18),
                const SizedBox(width: AthenaSpace.sm),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );
    final button = FilledButton(
      style: style,
      onPressed: loading ? null : onPressed,
      child: child,
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
