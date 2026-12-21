import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return AthenaDockSurface(
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final hasText = value.text.trim().isNotEmpty;
          return Padding(
            padding: const EdgeInsets.fromLTRB(
                AthenaSpace.lg, AthenaSpace.xs, AthenaSpace.sm, AthenaSpace.xs),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 5,
                    enabled: !sending,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    cursorColor: c.accent,
                    style: t.body,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Ask Athena anything about this research…',
                      hintStyle: t.bodySm.copyWith(color: c.textMuted),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: AthenaSpace.xs, vertical: AthenaSpace.md),
                    ),
                  ),
                ),
                if (value.text.isNotEmpty && !sending)
                  IconButton(
                    icon: Icon(Icons.close_rounded,
                        size: 18, color: c.textSecondary),
                    tooltip: 'Clear',
                    onPressed: controller.clear,
                  ),
                const SizedBox(width: AthenaSpace.xs),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: hasText || sending ? c.accent : c.surfaceSunken,
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: (sending || !hasText) ? null : onSend,
                    child: Center(
                      child: sending
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: c.onAccent),
                            )
                          : Icon(Icons.arrow_upward_rounded,
                              size: 20,
                              color: hasText ? c.onAccent : c.textMuted),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
