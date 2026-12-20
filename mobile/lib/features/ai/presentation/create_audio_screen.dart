import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/athena_top_bar.dart';
import '../../../core/widgets/ui/ui.dart';
import '../../papers/domain/audio_playback.dart';
import '../../papers/presentation/audio_player_notifier.dart';
import '../../papers/presentation/paper_audio_player_screen.dart';
import 'create_audio/audio_generate_footer.dart';
import 'create_audio/audio_length_picker.dart';
import 'create_audio/audio_source_input.dart';
import 'create_audio/audio_source_picker.dart';
import 'create_audio/audio_voice_picker.dart';
import 'user_credits_notifier.dart';

/// Screen 3: Create Audio / Research Synthesis Studio Screen
class CreateAudioScreen extends ConsumerStatefulWidget {
  final String? paperId;
  final String? initialTitle;

  const CreateAudioScreen({
    super.key,
    this.paperId,
    this.initialTitle,
  });

  @override
  ConsumerState<CreateAudioScreen> createState() => _CreateAudioScreenState();
}

class _CreateAudioScreenState extends ConsumerState<CreateAudioScreen> {
  late final TextEditingController _urlController;
  final _notesController = TextEditingController();
  int _selectedSource = 0; // 0: Link, 1: PDF, 2: Notes, 3: Voice
  String _selectedVoice = 'Mara';
  String _selectedLength = 'Standard · 12m';
  static const _lengths = ['Brief · 5m', 'Standard · 12m', 'Deep · 25m'];
  String? _selectedPdfName = 'neural_scaling_laws.pdf (2.4 MB)';
  bool _isRecording = false;
  int _recordedSeconds = 0;
  bool _isGenerating = false;
  String _generationStep = '';

  @override
  void initState() {
    super.initState();
    final defaultUrl = widget.paperId != null && widget.paperId!.isNotEmpty
        ? widget.paperId!
        : 'https://arxiv.org/abs/2403.12345';
    _urlController = TextEditingController(text: defaultUrl);
  }

  @override
  void dispose() {
    _urlController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int get _requiredCredits {
    if (_selectedLength.startsWith('Brief')) return 1;
    if (_selectedLength.startsWith('Standard')) return 2;
    return 3;
  }

  String get _lengthStats {
    if (_selectedLength.startsWith('Brief')) {
      return '~5 min · 1,020 words · English';
    }
    if (_selectedLength.startsWith('Standard')) {
      return '~12 min · 2,450 words · English';
    }
    return '~25 min · 5,100 words · English';
  }

  String? _extractPaperId(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final arxivMatch =
        RegExp(r'arxiv\.org/abs/([0-9]+\.[0-9]+)').firstMatch(trimmed);
    if (arxivMatch != null) return arxivMatch.group(1);
    final isUuid = RegExp(
            r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$')
        .hasMatch(trimmed);
    if (isUuid) return trimmed;
    if (RegExp(r'^\d{4}\.\d{4,5}(v\d+)?$').hasMatch(trimmed) ||
        trimmed.startsWith('arxiv:')) {
      return trimmed;
    }
    if (trimmed.startsWith('10.') || trimmed.startsWith('doi:')) return trimmed;
    return null;
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      setState(() {
        _urlController.text = data.text!;
      });
    }
  }

  Future<void> _startGeneration() async {
    final credits = ref.read(userCreditsProvider);
    if (credits < _requiredCredits) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text('Need $_requiredCredits credits, but you have $credits.'),
          backgroundColor: context.athenaColors.danger,
        ),
      );
      return;
    }

    String title = 'Synthesized Research Brief';
    if (_selectedSource == 0 && _urlController.text.isNotEmpty) {
      title = 'Synthesis: ${_urlController.text.split('/').last}';
    } else if (_selectedSource == 1 && _selectedPdfName != null) {
      title = 'Synthesis: ${_selectedPdfName!.split(' ').first}';
    } else if (_selectedSource == 2 && _notesController.text.isNotEmpty) {
      title = _notesController.text.split('\n').first.take(30);
    } else if (_selectedSource == 3) {
      title = 'Voice Memo Synthesis';
    }

    setState(() {
      _isGenerating = true;
      _generationStep = 'Extracting key findings & semantic structure…';
    });

    AudioTrack? backendTrack;
    final targetId = widget.paperId ?? _extractPaperId(_urlController.text);
    if (targetId != null && targetId.isNotEmpty) {
      try {
        final lengthCode = _selectedLength.startsWith('Brief')
            ? 'brief'
            : (_selectedLength.startsWith('Standard') ? 'standard' : 'deep');
        backendTrack = await ref.read(paperRepositoryProvider).synthesizeAudio(
              targetId,
              voice: _selectedVoice,
              length: lengthCode,
              focus: 'general',
            );
      } catch (_) {
        // Fall back gracefully to offline/local synthesis track
      }
    }

    if (!mounted) return;

    setState(() {
      _generationStep = 'Generating voice narration with $_selectedVoice…';
    });

    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;

    ref.read(userCreditsProvider.notifier).deduct(_requiredCredits);

    final newTrack = backendTrack ??
        AudioTrack(
          id: 'gen-${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          authorVenue:
              'AI Audio Synthesis · $_selectedVoice · $_selectedLength',
          totalDuration: _selectedLength.startsWith('Brief')
              ? const Duration(minutes: 5)
              : (_selectedLength.startsWith('Standard')
                  ? const Duration(minutes: 12)
                  : const Duration(minutes: 25)),
          chapters: [
            const AudioChapter(
              index: 1,
              title: '01 Overview & Core Claims',
              startOffset: Duration.zero,
              duration: Duration(minutes: 3, seconds: 30),
            ),
            const AudioChapter(
              index: 2,
              title: '02 Technical Deep Dive',
              startOffset: Duration(minutes: 3, seconds: 30),
              duration: Duration(minutes: 5, seconds: 0),
            ),
            const AudioChapter(
              index: 3,
              title: '03 Key Takeaways & Action Items',
              startOffset: Duration(minutes: 8, seconds: 30),
              duration: Duration(minutes: 3, seconds: 30),
            ),
          ],
          takeaways: const [
            'Multi-modal input structures yield high conceptual compression with zero retention loss.',
            'Audio narration enables asynchronous digestion during commuting and deep focus routines.',
          ],
          pullQuote: AudioQuote(
            quote:
                'Knowledge synthesis accelerates retention through focused audio immersion.',
            context: 'Synthesis output · $_selectedVoice',
            timestamp: const Duration(minutes: 1, seconds: 15),
          ),
          tags: [
            'Custom Synthesis',
            _selectedVoice,
            _selectedLength.split(' ').first
          ],
          gradientThemeIndex: 3,
        );

    await ref.read(audioPlayerProvider.notifier).playTrack(newTrack);

    setState(() {
      _isGenerating = false;
    });

    if (mounted) {
      unawaited(
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => const PaperAudioPlayerScreen(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final credits = ref.watch(userCreditsProvider);
    final t = context.athenaType;

    return AthenaScaffold(
      appBar: const AthenaTopBar(title: 'Create audio', isCloseButton: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
            horizontal: AthenaSpace.xl, vertical: AthenaSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'Synthesis source'),
            AudioSourcePicker(
              selected: _selectedSource,
              onChanged: (i) => setState(() => _selectedSource = i),
            ),
            const SizedBox(height: AthenaSpace.lg),
            AudioSourceInput(
              source: _selectedSource,
              urlController: _urlController,
              notesController: _notesController,
              pdfName: _selectedPdfName,
              isRecording: _isRecording,
              recordedSeconds: _recordedSeconds,
              onPaste: () => unawaited(_pasteFromClipboard()),
              onChangePdf: () => setState(() {
                _selectedPdfName = 'deep_attention_scaling.pdf (1.8 MB)';
              }),
              onToggleRecording: () => setState(() {
                _isRecording = !_isRecording;
                if (_isRecording) _recordedSeconds = 6;
              }),
            ),
            const SizedBox(height: AthenaSpace.sm),
            Text(
              'Athena extracts core theorems, methodologies, empirical metrics, and findings.',
              style: t.caption,
            ),
            const SizedBox(height: AthenaSpace.xl),
            const SectionHeader(title: 'Synthesis voice & style'),
            AudioVoicePicker(
              selected: _selectedVoice,
              onChanged: (v) => setState(() => _selectedVoice = v),
            ),
            const SizedBox(height: AthenaSpace.xl),
            const SectionHeader(title: 'Synthesis depth'),
            AudioLengthPicker(
              options: _lengths,
              selected: _selectedLength,
              stats: _lengthStats,
              credits: _requiredCredits,
              onChanged: (v) => setState(() => _selectedLength = v),
            ),
            const SizedBox(height: AthenaSpace.xl),
            AudioGenerateFooter(
              generating: _isGenerating,
              step: _generationStep,
              credits: credits,
              onGenerate: _startGeneration,
            ),
            const SizedBox(height: AthenaSpace.xl),
          ],
        ),
      ),
    );
  }
}

extension on String {
  String take(int n) => length <= n ? this : '${substring(0, n)}…';
}
