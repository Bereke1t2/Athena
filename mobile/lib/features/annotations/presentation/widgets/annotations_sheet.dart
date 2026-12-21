import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/annotation.dart';
import '../annotation_colors.dart';
import '../annotations_notifier.dart';
import 'add_annotation_dialog.dart';

/// Modal bottom sheet listing all reader highlights and margin notes on a paper.
class AnnotationsSheet extends ConsumerWidget {
  const AnnotationsSheet({
    super.key,
    required this.paperId,
    this.paperTitle,
  });

  final String paperId;
  final String? paperTitle;

  static Future<void> show(BuildContext context, {required String paperId, String? paperTitle}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => AnnotationsSheet(paperId: paperId, paperTitle: paperTitle),
    );
  }

  Future<void> _openAddDialog(BuildContext context, WidgetRef ref) async {
    final res = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AddAnnotationDialog(
        paperId: paperId,
        selectedText: 'Custom margin note on $paperTitle',
        pageNumber: 1,
      ),
    );

    if (res != null) {
      final note = res['note'] as String? ?? '';
      final color = res['color'] as AnnotationColor? ?? AnnotationColor.yellow;
      await ref.read(paperAnnotationsProvider(paperId).notifier).createAnnotation(
        selectedText: 'Margin note: ${note.isNotEmpty ? note : "Key takeaway"}',
        note: note,
        color: color,
        pageNumber: 1,
      );
    }
  }

  Future<void> _openEditDialog(BuildContext context, WidgetRef ref, Annotation annotation) async {
    final res = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AddAnnotationDialog(
        paperId: paperId,
        selectedText: annotation.selectedText,
        initialNote: annotation.note,
        initialColor: annotation.color,
        pageNumber: annotation.pageNumber,
        isEditing: true,
      ),
    );

    if (res != null) {
      final note = res['note'] as String?;
      final color = res['color'] as AnnotationColor?;
      await ref.read(paperAnnotationsProvider(paperId).notifier).updateAnnotation(
        id: annotation.id,
        note: note,
        color: color,
      );
    }
  }

  void _askAIAboutAnnotation(BuildContext context, Annotation annotation) {
    Navigator.of(context).pop();
    final prompt = 'Regarding this passage: "${annotation.selectedText}" - could you elaborate on this and explain its implications?';
    final encodedPrompt = Uri.encodeComponent(prompt);
    context.push('/papers/$paperId/chat?initialPrompt=$encodedPrompt');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.athenaColors;
    final t = context.athenaType;
    final state = ref.watch(paperAnnotationsProvider(paperId));

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, scrollController) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AthenaSpace.lg, AthenaSpace.sm, AthenaSpace.sm, AthenaSpace.md),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('Highlights & margin notes', style: t.titleSm),
                            const SizedBox(width: AthenaSpace.sm),
                            state.when(
                              data: (items) => AthenaBadge(label: '${items.length}'),
                              loading: () => const SizedBox.shrink(),
                              error: (_, __) => const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        const SizedBox(height: AthenaSpace.xs),
                        Text(
                          paperTitle ?? 'Paper notes',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.caption,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_rounded, size: 24),
                    tooltip: 'Add Margin Note',
                    onPressed: () => _openAddDialog(context, ref),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.borderSubtle),
            Expanded(
              child: state.when(
                loading: () => Center(child: CircularProgressIndicator(color: c.accent)),
                error: (err, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AthenaSpace.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline_rounded, size: 36, color: c.danger),
                        const SizedBox(height: AthenaSpace.sm),
                        Text('Failed to load annotations: $err', textAlign: TextAlign.center, style: t.bodySm),
                        const SizedBox(height: AthenaSpace.md),
                        AthenaButton(
                          label: 'Retry',
                          variant: AthenaButtonVariant.secondary,
                          size: AthenaButtonSize.sm,
                          onPressed: () => ref.read(paperAnnotationsProvider(paperId).notifier).load(),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.xxl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_note_rounded, size: 40, color: c.textMuted),
                            const SizedBox(height: AthenaSpace.md),
                            Text('No Highlights Yet', style: t.titleSm),
                            const SizedBox(height: AthenaSpace.sm),
                            Text(
                              'Select text while reading or tap below to record insights and margin notes.',
                              textAlign: TextAlign.center,
                              style: t.bodySm,
                            ),
                            const SizedBox(height: AthenaSpace.lg),
                            AthenaButton(
                              label: 'Add First Note',
                              icon: Icons.add_rounded,
                              onPressed: () => _openAddDialog(context, ref),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(AthenaSpace.lg, AthenaSpace.md, AthenaSpace.lg, AthenaSpace.xl),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: AthenaSpace.md),
                    itemBuilder: (ctx, index) {
                      final annotation = items[index];
                      final color = annotation.color;
                      return AthenaCard(
                        padding: const EdgeInsets.all(AthenaSpace.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(color: color.color, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: AthenaSpace.sm),
                                Text('Page ${annotation.pageNumber}', style: t.caption),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 18),
                                  tooltip: 'Edit Note',
                                  onPressed: () => _openEditDialog(context, ref, annotation),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                  tooltip: 'Delete',
                                  onPressed: () async {
                                    await ref
                                        .read(paperAnnotationsProvider(paperId).notifier)
                                        .deleteAnnotation(annotation.id);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: AthenaSpace.xs),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.md, vertical: AthenaSpace.sm),
                              decoration: BoxDecoration(
                                color: color.tint,
                                borderRadius: AthenaRadius.smAll,
                                border: Border(left: BorderSide(color: color.color, width: 4)),
                              ),
                              child: Text(
                                annotation.selectedText,
                                style: t.bodySm.copyWith(fontStyle: FontStyle.italic, color: c.textPrimary),
                              ),
                            ),
                            if (annotation.note.isNotEmpty) ...[
                              const SizedBox(height: AthenaSpace.sm),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 3, right: AthenaSpace.sm),
                                    child: Icon(Icons.chat_bubble_outline_rounded, size: 14, color: c.textSecondary),
                                  ),
                                  Expanded(child: Text(annotation.note, style: t.body)),
                                ],
                              ),
                            ],
                            const SizedBox(height: AthenaSpace.sm),
                            Align(
                              alignment: Alignment.centerRight,
                              child: AthenaButton(
                                label: 'Ask AI about this',
                                icon: Icons.auto_awesome_rounded,
                                variant: AthenaButtonVariant.secondary,
                                size: AthenaButtonSize.sm,
                                onPressed: () => _askAIAboutAnnotation(context, annotation),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
