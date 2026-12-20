import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';
import '../../domain/annotation.dart';
import '../annotation_colors.dart';

/// Dialog to create or edit a paper text highlight and margin note.
class AddAnnotationDialog extends StatefulWidget {
  const AddAnnotationDialog({
    super.key,
    required this.paperId,
    required this.selectedText,
    this.initialNote = '',
    this.initialColor = AnnotationColor.yellow,
    this.pageNumber = 1,
    this.sectionIndex = 0,
    this.isEditing = false,
  });

  final String paperId;
  final String selectedText;
  final String initialNote;
  final AnnotationColor initialColor;
  final int pageNumber;
  final int sectionIndex;
  final bool isEditing;

  @override
  State<AddAnnotationDialog> createState() => _AddAnnotationDialogState();
}

class _AddAnnotationDialogState extends State<AddAnnotationDialog> {
  late final TextEditingController _noteController;
  late AnnotationColor _selectedColor;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.initialNote);
    _selectedColor = widget.initialColor;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;

    OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
          borderRadius: AthenaRadius.mdAll,
          borderSide: BorderSide(color: color, width: width),
        );

    return Dialog(
      backgroundColor: c.surfaceBase,
      shape: RoundedRectangleBorder(
        borderRadius: AthenaRadius.lgAll,
        side: BorderSide(color: c.borderSubtle),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: AthenaSpace.xl, vertical: AthenaSpace.xl),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AthenaSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AthenaSpace.sm),
                  decoration: BoxDecoration(color: _selectedColor.tint, shape: BoxShape.circle),
                  child: Icon(Icons.format_quote_rounded, size: 18, color: _selectedColor.color),
                ),
                const SizedBox(width: AthenaSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.isEditing ? 'Edit margin note' : 'New highlight & note', style: t.titleSm),
                      Text('Page ${widget.pageNumber}', style: t.caption),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: 'Close',
                ),
              ],
            ),
            const SizedBox(height: AthenaSpace.lg),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: AthenaSpace.md, vertical: AthenaSpace.md),
              decoration: BoxDecoration(
                color: _selectedColor.tint,
                borderRadius: AthenaRadius.smAll,
                border: Border(left: BorderSide(color: _selectedColor.color, width: 4)),
              ),
              child: Text(
                widget.selectedText.trim().isEmpty ? '(No text selected)' : widget.selectedText.trim(),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: t.bodySm.copyWith(fontStyle: FontStyle.italic, color: c.textPrimary),
              ),
            ),
            const SizedBox(height: AthenaSpace.lg),
            Text('Highlight color', style: t.label),
            const SizedBox(height: AthenaSpace.sm),
            Row(
              children: AnnotationColor.values.map((color) {
                final isSelected = color == _selectedColor;
                return Padding(
                  padding: const EdgeInsets.only(right: AthenaSpace.md),
                  child: InkWell(
                    onTap: () => setState(() => _selectedColor = color),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color.color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? c.textPrimary : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? const Icon(Icons.check_rounded, size: 18, color: AthenaPalette.white)
                          : null,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AthenaSpace.lg),
            Text('Margin note (optional)', style: t.label),
            const SizedBox(height: AthenaSpace.sm),
            TextField(
              controller: _noteController,
              maxLines: 3,
              style: t.body,
              decoration: InputDecoration(
                hintText: 'Record insights, synthesis, or follow-up questions…',
                hintStyle: t.bodySm.copyWith(color: c.textMuted),
                filled: true,
                fillColor: c.surfaceSunken,
                contentPadding: const EdgeInsets.all(AthenaSpace.md),
                border: border(c.borderSubtle),
                enabledBorder: border(c.borderSubtle),
                focusedBorder: border(c.accent, 1.5),
              ),
            ),
            const SizedBox(height: AthenaSpace.xl),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AthenaButton(
                  label: 'Cancel',
                  variant: AthenaButtonVariant.ghost,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: AthenaSpace.sm),
                AthenaButton(
                  label: widget.isEditing ? 'Save Changes' : 'Save Highlight',
                  loading: _isSaving,
                  onPressed: () {
                    setState(() => _isSaving = true);
                    Navigator.of(context).pop({
                      'note': _noteController.text.trim(),
                      'color': _selectedColor,
                    });
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
