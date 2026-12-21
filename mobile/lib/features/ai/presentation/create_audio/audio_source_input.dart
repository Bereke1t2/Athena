import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/ui/ui.dart';

class AudioSourceInput extends StatelessWidget {
  const AudioSourceInput({
    super.key,
    required this.source,
    required this.urlController,
    required this.notesController,
    required this.pdfName,
    required this.isRecording,
    required this.recordedSeconds,
    required this.onPaste,
    required this.onChangePdf,
    required this.onToggleRecording,
  });

  final int source;
  final TextEditingController urlController;
  final TextEditingController notesController;
  final String? pdfName;
  final bool isRecording;
  final int recordedSeconds;
  final VoidCallback onPaste;
  final VoidCallback onChangePdf;
  final VoidCallback onToggleRecording;

  @override
  Widget build(BuildContext context) {
    final c = context.athenaColors;
    final t = context.athenaType;
    switch (source) {
      case 0:
        return Row(
          children: [
            Expanded(
              child: TextField(
                controller: urlController,
                style: t.body,
                decoration: const InputDecoration(
                  hintText: 'Paste arXiv URL, DOI, or paper link…',
                ),
              ),
            ),
            const SizedBox(width: AthenaSpace.sm),
            AthenaButton(
              label: 'Paste',
              size: AthenaButtonSize.sm,
              variant: AthenaButtonVariant.secondary,
              onPressed: onPaste,
            ),
          ],
        );
      case 1:
        return AthenaCard(
          child: Row(
            children: [
              Icon(Icons.picture_as_pdf_outlined, color: c.textSecondary),
              const SizedBox(width: AthenaSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pdfName ?? 'Select document', style: t.label),
                    Text('Extracted with pgvector embeddings',
                        style: t.caption),
                  ],
                ),
              ),
              TextButton(onPressed: onChangePdf, child: const Text('Change')),
            ],
          ),
        );
      case 2:
        return TextField(
          controller: notesController,
          minLines: 3,
          maxLines: 5,
          style: t.body,
          decoration: const InputDecoration(
            hintText:
                'Type or paste your research notes, bullet points, or thoughts…',
          ),
        );
      default:
        return AthenaCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRecording
                          ? 'Recording voice memo…'
                          : 'Tap to start speaking',
                      style: t.label
                          .copyWith(color: isRecording ? c.danger : null),
                    ),
                    Text(
                      isRecording
                          ? '00:0$recordedSeconds / 05:00'
                          : 'Speak up to 5 min of research thoughts',
                      style: t.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AthenaSpace.md),
              AthenaIconButton(
                icon: isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                tooltip: isRecording ? 'Stop recording' : 'Start recording',
                size: 48,
                iconSize: 22,
                backgroundColor: isRecording ? c.danger : c.accent,
                borderColor: Colors.transparent,
                iconColor: c.onAccent,
                onPressed: onToggleRecording,
              ),
            ],
          ),
        );
    }
  }
}
