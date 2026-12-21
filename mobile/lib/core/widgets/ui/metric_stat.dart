import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class MetricStat extends StatelessWidget {
  const MetricStat({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: t.title),
        const SizedBox(height: AthenaSpace.xs),
        Text(label, style: t.caption),
      ],
    );
  }
}
