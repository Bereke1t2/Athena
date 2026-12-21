import 'package:athena/core/di.dart';
import 'package:athena/core/prefs/saved_papers.dart';
import 'package:athena/core/prefs/user_preferences.dart';
import 'package:athena/features/papers/domain/article_content.dart';
import 'package:athena/features/papers/domain/audio_playback.dart';
import 'package:athena/features/papers/domain/citation_graph.dart';
import 'package:athena/features/papers/domain/paper.dart';
import 'package:athena/features/papers/domain/paper_repository.dart';
import 'package:athena/features/papers/presentation/paper_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeTabsPaperRepository implements PaperRepository {
  _FakeTabsPaperRepository(this.detail);

  final PaperDetail detail;

  @override
  Future<PaperDetail> getById(String id) async => detail;

  @override
  Future<ArticleContent> getArticleContent(String id) async =>
      throw UnimplementedError();

  @override
  Future<String> exportCitation(String id, String format) async =>
      throw UnimplementedError();

  @override
  Future<List<PaperSummary>> getCitations(String id,
          {String direction = 'in', int limit = 20}) async =>
      [];

  @override
  Future<List<PaperSummary>> getRelated(String id, {int limit = 10}) async =>
      [];

  @override
  Future<CitationGraph> getCitationGraph(String id,
          {int depth = 1, int limit = 25}) async =>
      CitationGraph(rootId: id, nodes: const [], edges: const []);

  @override
  Future<AudioTrack> synthesizeAudio(
    String id, {
    String voice = 'Alloy',
    String length = 'standard',
    String focus = 'general',
  }) async =>
      throw UnimplementedError();

  @override
  Future<AuthorDetail> getAuthorById(String id) async =>
      throw UnimplementedError();

  @override
  Future<AuthorWorks> getAuthorPapers(String id,
          {String sort = 'citations', int limit = 20, int offset = 0}) async =>
      const AuthorWorks(items: [], total: 0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await UserPreferences.instance.load();
    await SavedPapers.prime();
  });

  const paper = PaperDetail(
    summary: PaperSummary(
      id: 'paper-tabs-1',
      title: 'Tabbed Detail Paper',
      abstract: 'A short abstract for the tabbed layout.',
      publishedOn: null,
      year: 2024,
      venueName: 'ICML',
      publicationType: 'conference_paper',
      oaStatus: 'gold',
      isOpenAccess: true,
      citedByCount: 12,
    ),
    language: 'en',
    license: '',
    bestOaUrl: 'https://example.org/paper.pdf',
    doi: '',
    arxivId: '',
    authors: [AuthorLine(id: 'a1', name: 'Ada Lovelace')],
    topics: [],
    versions: [],
    referenceCount: 3,
    sources: ['arxiv'],
  );

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          paperRepositoryProvider
              .overrideWithValue(_FakeTabsPaperRepository(paper))
        ],
        child: const MaterialApp(home: PaperDetailScreen(id: 'paper-tabs-1')),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('mobile layout shows tabs with overview first and swaps content',
      (tester) async {
    await pump(tester);

    for (final label in ['Overview', 'AI', 'Code & Data', 'Citations']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Abstract'), findsOneWidget);
    expect(find.text('Code & Datasets'), findsNothing);

    await tester.tap(find.text('Code & Data'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Code & Datasets'), findsOneWidget);
    expect(find.text('Abstract'), findsNothing);
  });

  testWidgets('sticky action bar exposes read, ask, listen, save and more',
      (tester) async {
    await pump(tester);

    expect(find.text('Open PDF'), findsOneWidget);
    expect(find.byTooltip('Ask AI'), findsOneWidget);
    expect(find.byTooltip('Listen'), findsOneWidget);
    expect(find.byTooltip('Save for later'), findsOneWidget);
    expect(find.byTooltip('More actions'), findsOneWidget);

    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    expect(find.text('Add to collection'), findsOneWidget);
    expect(find.text('Cite & Export'), findsOneWidget);
  });
}
