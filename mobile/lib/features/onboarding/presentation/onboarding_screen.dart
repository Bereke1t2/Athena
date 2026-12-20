import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di.dart';
import '../../../core/prefs/prefs_providers.dart';
import '../../../core/prefs/user_preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_branding.dart';
import '../../../core/widgets/dot_grid_background.dart';
import '../../topics/domain/topic.dart';

const _fallbackTopics = <Topic>[
  Topic(slug: 'design', name: 'Design', kind: 'topic', paperCountEstimate: 120),
  Topic(
      slug: 'ai-tech',
      name: 'AI & Tech',
      kind: 'field',
      paperCountEstimate: 5400),
  Topic(
      slug: 'product', name: 'Product', kind: 'topic', paperCountEstimate: 230),
  Topic(
      slug: 'psychology',
      name: 'Psychology',
      kind: 'field',
      paperCountEstimate: 1400),
  Topic(
      slug: 'business',
      name: 'Business',
      kind: 'field',
      paperCountEstimate: 3200),
  Topic(
      slug: 'history', name: 'History', kind: 'field', paperCountEstimate: 980),
  Topic(
      slug: 'health', name: 'Health', kind: 'field', paperCountEstimate: 4100),
  Topic(
      slug: 'finance',
      name: 'Finance',
      kind: 'field',
      paperCountEstimate: 2100),
  Topic(
      slug: 'culture', name: 'Culture', kind: 'topic', paperCountEstimate: 450),
  Topic(
      slug: 'climate', name: 'Climate', kind: 'field', paperCountEstimate: 870),
  Topic(
      slug: 'startups',
      name: 'Startups',
      kind: 'topic',
      paperCountEstimate: 620),
  Topic(
      slug: 'film',
      name: 'Film & Media',
      kind: 'topic',
      paperCountEstimate: 310),
  Topic(
      slug: 'machine-learning',
      name: 'Machine Learning',
      kind: 'field',
      paperCountEstimate: 4200),
  Topic(
      slug: 'neuroscience',
      name: 'Neuroscience',
      kind: 'field',
      paperCountEstimate: 1900),
  Topic(
      slug: 'physics',
      name: 'Physics',
      kind: 'field',
      paperCountEstimate: 2400),
  Topic(
      slug: 'robotics',
      name: 'Robotics',
      kind: 'topic',
      paperCountEstimate: 1100),
];

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _minSelection = 3;

  List<Topic>? _topics;
  final Set<String> _selected = {'design', 'ai-tech', 'business'};

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  Future<void> _loadTopics() async {
    try {
      final page = await ref.read(topicsRepositoryProvider).list(limit: 100);
      if (!mounted) return;
      setState(() {
        final items = page.items
            .where((t) => t.kind == 'field' || t.paperCountEstimate >= 0)
            .toList();
        if (items.isNotEmpty) {
          _topics = items;
        } else {
          _topics = _fallbackTopics;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _topics = _fallbackTopics;
      });
    }
  }

  void _toggle(String slug) {
    setState(() {
      if (_selected.contains(slug)) {
        _selected.remove(slug);
      } else if (_selected.length < UserPreferences.maxTopics) {
        _selected.add(slug);
      }
    });
  }

  Future<void> _finish() async {
    if (_selected.isEmpty) {
      _selected.addAll(['ai-tech', 'machine-learning', 'neuroscience']);
    }
    ref.read(selectedTopicsProvider.notifier).replace(_selected.toList());
    if (context.mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final topics = _topics ?? _fallbackTopics;
    final canContinue = _selected.length >= _minSelection;

    return Scaffold(
      backgroundColor: context.athenaColors.canvas,
      body: DotGridBackground(
        showDots: true,
        child: SafeArea(
          child: Column(
            children: [
              // Top Bar: Step Indicator & Skip Action
              AnimatedEntrance(
                delay: const Duration(milliseconds: 50),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: context.athenaColors.surfaceSunken,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'STEP 01 — PERSONALIZE',
                          style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w800, color: context.athenaColors.textSecondary),
                        ),
                      ),
                      TextButton(
                        onPressed: _finish,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                        ),
                        child: Text(
                          'Skip',
                          style: context.athenaType.bodySm.copyWith(fontWeight: FontWeight.w700, color: context.athenaColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      // Main Bold Headline
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 100),
                        child: Text(
                          'Turn anything you\nread into audio you\nfinish.',
                          style: context.athenaType.display,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Subtitle
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 150),
                        child: Text(
                          'Choose at least 3 topics. Athena shapes a daily listening brief around them.',
                          style: context.athenaType.bodySm,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Topic Chips Wrap (Listenly pill chips)
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 200),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 10,
                          children: [
                            for (final t in topics)
                              _TopicPill(
                                topic: t,
                                isSelected: _selected.contains(t.slug),
                                onTap: () => _toggle(t.slug),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Selected Topics Counter Badge
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 250),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: context.athenaColors.surfaceBase,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: context.athenaColors.borderSubtle,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: context.athenaColors.accent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${_selected.length} selected',
                                  style: context.athenaType.caption.copyWith(color: context.athenaColors.onAccent, fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                canContinue
                                    ? 'Ready to continue'
                                    : 'min 3 to continue',
                                style: context.athenaType.caption.copyWith(color: context.athenaColors.textSecondary, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      // 3-Column Metrics / Trust Stats
                      AnimatedEntrance(
                        delay: const Duration(milliseconds: 300),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 16),
                          decoration: BoxDecoration(
                            color: context.athenaColors.surfaceBase,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: context.athenaColors.borderSubtle,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              const _MetricColumn(
                                value: '40k',
                                label: 'daily listeners',
                              ),
                              Container(
                                width: 1,
                                height: 32,
                                color: context.athenaColors.borderSubtle,
                              ),
                              const _MetricColumn(
                                value: '4.9',
                                label: 'avg listener rating',
                              ),
                              Container(
                                width: 1,
                                height: 32,
                                color: context.athenaColors.borderSubtle,
                              ),
                              const _MetricColumn(
                                value: '12',
                                label: 'languages',
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Bottom CTA Section
              AnimatedEntrance(
                delay: const Duration(milliseconds: 350),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: canContinue
                                ? (context.athenaColors.accent)
                                : (context.athenaColors.borderStrong),
                            foregroundColor: canContinue
                                ? (context.athenaColors.surfaceBase)
                                : (context.athenaColors.textMuted),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          onPressed: canContinue ? _finish : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Continue',
                                style: context.athenaType.titleSm.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '►',
                                style: context.athenaType.caption.copyWith(color: context.athenaType.color),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Takes about 30 seconds · you can re-tune later',
                        style: context.athenaType.caption.copyWith(color: context.athenaColors.textSecondary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicPill extends StatelessWidget {
  const _TopicPill({
    required this.topic,
    required this.isSelected,
    required this.onTap,
  });

  final Topic topic;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? (context.athenaColors.accent)
                : context.athenaColors.surfaceBase,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected
                  ? (context.athenaColors.accent)
                  : (context.athenaColors.borderSubtle),
              width: 1.2,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: context.athenaColors.accent.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSelected) ...[
                Text(
                  '• ',
                  style: context.athenaType.body.copyWith(fontWeight: FontWeight.w900, color: context.athenaColors.surfaceBase),
                ),
              ],
              Text(
                topic.name,
                style: context.athenaType.bodySm.copyWith(fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600, color: isSelected
                      ? (context.athenaColors.surfaceBase)
                      : (context.athenaColors.textPrimary)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: context.athenaType.title.copyWith(fontWeight: FontWeight.w900, color: context.athenaColors.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: context.athenaType.caption.copyWith(fontWeight: FontWeight.w600, color: context.athenaColors.textSecondary),
        ),
      ],
    );
  }
}
