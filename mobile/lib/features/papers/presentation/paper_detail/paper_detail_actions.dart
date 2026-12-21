import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/prefs/saved_papers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../comparison/domain/comparison_tray_models.dart';
import '../../../comparison/presentation/comparison_tray_notifier.dart';
import '../../domain/paper.dart';
import '../../domain/pdf_repository.dart';

String? paperPdfUrl(PaperDetail paper) => resolvePdfUrl(paper);
String? paperWebUrl(PaperDetail paper) => resolveWebUrl(paper);

void openPaperReader(BuildContext context, PaperDetail paper) {
  final encodedTitle = Uri.encodeComponent(paper.title);
  context.push('/papers/${paper.summary.id}/reader?title=$encodedTitle');
}

void openPaperPdf(BuildContext context, PaperDetail paper) {
  final url = paperPdfUrl(paper)!;
  context.push('/papers/${paper.summary.id}/pdf'
      '?url=${Uri.encodeComponent(url)}'
      '&title=${Uri.encodeComponent(paper.title)}');
}

void readPaper(BuildContext context, PaperDetail paper) {
  if (paperPdfUrl(paper) != null) {
    openPaperPdf(context, paper);
  } else {
    openPaperReader(context, paper);
  }
}

void openPaperChat(BuildContext context, PaperDetail paper) {
  context.push(
      '/papers/${paper.summary.id}/chat?title=${Uri.encodeComponent(paper.title)}');
}

void openPaperAudio(BuildContext context, PaperDetail paper) {
  context.push(
      '/create-audio?paperId=${paper.summary.id}&title=${Uri.encodeComponent(paper.title)}');
}

Future<void> openPaperLink(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invalid link URL')),
    );
    return;
  }
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the link in a browser')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the link in a browser')),
      );
    }
  }
}

String? paperCodeUrl(PaperDetail paper) {
  final url = paper.codeRepositories.isNotEmpty
      ? paper.codeRepositories.first.url
      : (paper.summary.primaryCodeUrl ?? '');
  return url.isEmpty ? null : url;
}

void sharePaper(BuildContext context, PaperDetail paper) {
  final authorsList = paper.authors.map((a) => a.name).toList();
  final authorsStr = authorsList.isEmpty
      ? ''
      : (authorsList.length <= 3
          ? authorsList.join(', ')
          : '${authorsList.take(3).join(", ")} et al.');
  final venueYear = [
    if (paper.summary.venueName.isNotEmpty) paper.summary.venueName,
    if (paper.summary.year > 0) '${paper.summary.year}',
  ].join(' · ');

  final link = paper.doi.isNotEmpty
      ? (paper.doi.startsWith('http')
          ? paper.doi
          : 'https://doi.org/${paper.doi}')
      : (paper.arxivId.isNotEmpty
          ? 'https://arxiv.org/abs/${paper.arxivId}'
          : (paper.bestOaUrl.isNotEmpty
              ? paper.bestOaUrl
              : 'https://athena.app/papers/${paper.summary.id}'));

  final shareText = [
    paper.title,
    if (authorsStr.isNotEmpty) 'Authors: $authorsStr',
    if (venueYear.isNotEmpty) venueYear,
    'Link: $link',
  ].join('\n');

  Clipboard.setData(ClipboardData(text: shareText));
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: const Text('Paper details & link copied to clipboard'),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
      action: SnackBarAction(
        label: 'OK',
        textColor: context.athenaColors.accent,
        onPressed: () {},
      ),
    ),
  );
}

void toggleCompare(BuildContext context, WidgetRef ref, PaperDetail paper) {
  final trayItem = ComparisonTrayItem(
    paperId: paper.summary.id,
    title: paper.summary.title,
    authors: paper.authors.map((a) => a.name).toList(),
    year: paper.summary.year,
    venue: paper.summary.venueName,
  );
  final isNowIn =
      ref.read(comparisonTrayProvider.notifier).togglePaper(trayItem);
  final currentTray = ref.read(comparisonTrayProvider);
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        isNowIn
            ? 'Added to comparison tray (${currentTray.count}/4)'
            : 'Removed from comparison tray',
      ),
      behavior: SnackBarBehavior.floating,
      action: isNowIn && currentTray.canCompare
          ? SnackBarAction(
              label: 'Compare (${currentTray.count})',
              textColor: context.athenaColors.accent,
              onPressed: () => context
                  .push('/compare?ids=${currentTray.paperIds.join(',')}'),
            )
          : null,
    ),
  );
}

SavedPaper savedPaperOf(PaperDetail paper) => SavedPaper(
      id: paper.summary.id,
      title: paper.title,
      venue: paper.summary.venueName,
      year: paper.summary.year,
      citedByCount: paper.summary.citedByCount,
      savedAt: DateTime.now(),
    );

void toggleSaved(BuildContext context, WidgetRef ref, PaperDetail paper) {
  final isSaved =
      ref.read(savedPapersProvider).any((p) => p.id == paper.summary.id);
  ref.read(savedPapersProvider.notifier).toggle(savedPaperOf(paper));
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(isSaved ? 'Removed from saved' : 'Saved to your library'),
      duration: const Duration(seconds: 2),
    ));
}
