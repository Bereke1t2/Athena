import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class AthenaSkeleton extends StatefulWidget {
  const AthenaSkeleton({super.key, this.height = 16, this.width, this.radius = AthenaRadius.sm});

  final double height;
  final double? width;
  final double radius;

  @override
  State<AthenaSkeleton> createState() => _AthenaSkeletonState();
}

class _AthenaSkeletonState extends State<AthenaSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: Color.lerp(c.surfaceSunken, c.borderSubtle, _ctrl.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

class AthenaSkeletonList extends StatelessWidget {
  const AthenaSkeletonList({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AthenaSpace.lg),
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: AthenaSpace.md),
      itemBuilder: (_, __) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AthenaSkeleton(height: 12, width: 120),
          SizedBox(height: AthenaSpace.sm),
          AthenaSkeleton(height: 20),
          SizedBox(height: AthenaSpace.sm),
          AthenaSkeleton(height: 14, width: 200),
        ],
      ),
    );
  }
}
