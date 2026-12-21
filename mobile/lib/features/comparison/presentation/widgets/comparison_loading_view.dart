import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class ComparisonLoadingView extends StatelessWidget {
  const ComparisonLoadingView({super.key, required this.paperCount});

  final int paperCount;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AthenaSpace.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: c.accent),
            const SizedBox(height: AthenaSpace.xl),
            Text('Synthesizing Comparison Matrix', style: t.titleSm),
            const SizedBox(height: AthenaSpace.sm),
            Text(
              'Analyzing methodology, findings, consensus, and divergences across $paperCount papers...',
              textAlign: TextAlign.center,
              style: t.bodySm,
            ),
          ],
        ),
      ),
    );
  }
}
