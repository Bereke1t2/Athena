import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/digest_models.dart';

class DigestPulseStrip extends StatelessWidget {
  const DigestPulseStrip({super.key, required this.pulses});

  final List<TopicPulse> pulses;

  @override
  Widget build(BuildContext context) {
    final t = context.athenaType;
    final c = context.athenaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Topic velocity and pulse'),
        SizedBox(
          height: 136,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: pulses.length,
            separatorBuilder: (_, __) => const SizedBox(width: AthenaSpace.md),
            itemBuilder: (context, i) {
              final pulse = pulses[i];
              return SizedBox(
                width: 176,
                child: AthenaCard(
                  padding: const EdgeInsets.all(AthenaSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(pulse.topicName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.label),
                      Text(
                        '+${pulse.velocity.toStringAsFixed(1)}x velocity',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.caption.copyWith(color: c.textPrimary),
                      ),
                      SizedBox(
                        height: 24,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _VelocitySparklinePainter(
                              velocity: pulse.velocity, color: c.accent),
                        ),
                      ),
                      Text('${pulse.paperCount} recent papers',
                          style: t.caption),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _VelocitySparklinePainter extends CustomPainter {
  const _VelocitySparklinePainter(
      {required this.velocity, required this.color});

  final double velocity;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final h = size.height;
    final w = size.width;
    final vFactor = (velocity / 3.0).clamp(0.2, 1.2);
    final p0 = Offset(0, h * 0.85);
    final p1 = Offset(w * 0.35, h * (0.85 - (0.35 * vFactor)));
    final p2 = Offset(w * 0.7, h * (0.85 - (0.55 * vFactor)));
    final p3 = Offset(w, h * (0.85 - (0.80 * vFactor)).clamp(2.0, h - 2.0));

    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, p3.dx, p3.dy);
    final fillPath = Path.from(path)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(p3, 3, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _VelocitySparklinePainter old) =>
      old.velocity != velocity || old.color != color;
}
