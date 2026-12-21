import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class ComparisonPaperIdField extends StatelessWidget {
  const ComparisonPaperIdField({
    super.key,
    required this.controller,
    required this.buttonLabel,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String buttonLabel;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'Enter paper UUID or DOI...',
              isDense: true,
            ),
          ),
        ),
        const SizedBox(width: AthenaSpace.sm),
        AthenaButton(
          label: buttonLabel,
          size: AthenaButtonSize.sm,
          onPressed: () {
            final val = controller.text.trim();
            if (val.isNotEmpty) onSubmit(val);
          },
        ),
      ],
    );
  }
}
