import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AthenaSegmented<T> extends StatelessWidget {
  const AthenaSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return Container(
      padding: const EdgeInsets.all(AthenaSpace.xs),
      decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: AthenaRadius.pillAll),
      child: Row(
        children: [
          for (final e in options.entries)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: AthenaSpace.sm),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: e.key == value ? c.surfaceBase : Colors.transparent,
                    borderRadius: AthenaRadius.pillAll,
                  ),
                  child: Text(
                    e.value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: e.key == value ? c.textPrimary : c.textMuted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
