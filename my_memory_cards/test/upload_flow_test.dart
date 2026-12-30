import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/deck_repository.dart';
import 'package:my_memory_cards/models/language.dart';
import 'package:my_memory_cards/models/upload_job.dart';
import 'package:my_memory_cards/providers/credits_provider.dart';
import 'package:my_memory_cards/providers/providers.dart';
import 'package:my_memory_cards/providers/settings_providers.dart';
import 'package:my_memory_cards/providers/upload_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 400 KB -> 8 normalized pages -> 1 credit.
const _book = PickedBook(fileName: 'mi_libro_favorito.pdf', sizeBytes: 400000);

Future<ProviderContainer> _container(
    [Map<String, Object> prefsValues = const {}]) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    deckRepositoryProvider.overrideWithValue(MockDeckRepository.withDecks([])),
  ]);
  addTearDown(container.dispose);
  await container.read(decksProvider.future);
  return container;
}

void main() {
  test('start quotes the book with the default target language', () async {
    final container = await _container({'defaultTargetLanguage': 'de'});
    final notifier = container.read(uploadFlowProvider.notifier);

    final rejection = notifier.start(_book);

    expect(rejection, isNull);
    final job = container.read(uploadFlowProvider)!;
    expect(job.status, JobStatus.quoted);
    expect(job.fileName, 'mi_libro_favorito.pdf');
    expect(job.title, 'Mi Libro Favorito');
    expect(job.normalizedPages, 8);
    expect(job.quotedCredits, 1);
    expect(job.targetLanguage, AppLanguage.de);
    expect(job.chapterTitles, isNotEmpty);
  });

  test('start returns the rejection and stays idle for bad documents',
      () async {
    final container = await _container();
    final notifier = container.read(uploadFlowProvider.notifier);

    final rejection = notifier.start(
        const PickedBook(fileName: 'scan_of_book.pdf', sizeBytes: 400000));

    expect(rejection, isNotNull);
    expect(rejection!.reason, contains('scan'));
    expect(container.read(uploadFlowProvider), isNull);
  });

  test('languages are editable and conflicts are flagged (plan L3)', () async {
    final container = await _container();
    final notifier = container.read(uploadFlowProvider.notifier)..start(_book);

    notifier.setSourceLanguage(AppLanguage.de);
    notifier.setTargetLanguage(AppLanguage.de);
    expect(notifier.languagesConflict, isTrue);

    notifier.setTargetLanguage(AppLanguage.fr);
    expect(notifier.languagesConflict, isFalse);
    final job = container.read(uploadFlowProvider)!;
    expect(job.sourceLanguage, AppLanguage.de);
    expect(job.targetLanguage, AppLanguage.fr);
  });

  test('confirm charges the quote and marks the job paid', () async {
    final container = await _container({'defaultTargetLanguage': 'de'});
    final notifier = container.read(uploadFlowProvider.notifier)..start(_book);

    final paid = await notifier.confirm();

    expect(paid, isTrue);
    expect(container.read(uploadFlowProvider)!.status, JobStatus.paid);
    expect(container.read(creditsProvider), 4); // 5 starting - 1
  });

  test('confirm refuses when credits are short, leaving the quote intact',
      () async {
    final container = await _container(
        {'creditBalance': 0, 'defaultTargetLanguage': 'de'});
    final notifier = container.read(uploadFlowProvider.notifier)..start(_book);

    final paid = await notifier.confirm();

    expect(paid, isFalse);
    expect(container.read(uploadFlowProvider)!.status, JobStatus.quoted);
    expect(container.read(creditsProvider), 0);
  });

  test('confirm refuses while the language pair conflicts', () async {
    final container = await _container();
    final notifier = container.read(uploadFlowProvider.notifier)..start(_book);
    notifier.setTargetLanguage(
        container.read(uploadFlowProvider)!.sourceLanguage);

    final paid = await notifier.confirm();

    expect(paid, isFalse);
    expect(container.read(uploadFlowProvider)!.status, JobStatus.quoted);
    expect(container.read(creditsProvider), 5);
  });

  test('runProcessing walks the pipeline and delivers the deck', () async {
    final container = await _container({'defaultTargetLanguage': 'de'});
    final notifier = container.read(uploadFlowProvider.notifier)..start(_book);
    await notifier.confirm();

    final seen = <JobStatus>[];
    container.listen(uploadFlowProvider, (_, job) {
      if (job != null) seen.add(job.status);
    });

    await notifier.runProcessing(unit: Duration.zero);

    final job = container.read(uploadFlowProvider)!;
    expect(job.status, JobStatus.ready);
    expect(
      seen,
      containsAllInOrder([
        JobStatus.extracting,
        JobStatus.generating,
        JobStatus.filtering,
        JobStatus.ready,
      ]),
    );

    final decks = await container.read(decksProvider.future);
    expect(decks, hasLength(1));
    expect(decks.single.title, 'Mi Libro Favorito');
    expect(decks.single.targetLanguage, 'de');
    expect(notifier.readyDeckId, decks.single.id);
  });

  test('reset during processing abandons the job without adding a deck',
      () async {
    final container = await _container({'defaultTargetLanguage': 'de'});
    final notifier = container.read(uploadFlowProvider.notifier)..start(_book);
    await notifier.confirm();

    final running = notifier.runProcessing(unit: Duration.zero);
    notifier.reset();
    await running;

    expect(container.read(uploadFlowProvider), isNull);
    expect(await container.read(decksProvider.future), isEmpty);
  });

  group('closing the app after paying', () {
    /// A second launch on the same storage and decks.
    Future<ProviderContainer> relaunch(ProviderContainer previous) async {
      final container = ProviderContainer(overrides: [
        sharedPreferencesProvider
            .overrideWithValue(previous.read(sharedPreferencesProvider)),
        deckRepositoryProvider
            .overrideWithValue(previous.read(deckRepositoryProvider)),
      ]);
      addTearDown(container.dispose);
      return container;
    }

    test('resumes the book without charging again, then forgets it', () async {
      final first = await _container({'defaultTargetLanguage': 'de'});
      final notifier = first.read(uploadFlowProvider.notifier)..start(_book);
      await notifier.confirm();
      final paidJob = first.read(uploadFlowProvider)!;
      // Interrupted midway through the pipeline.
      final running = notifier.runProcessing(unit: Duration.zero);
      notifier.reset();
      await running;

      final second = await relaunch(first);
      final restored = second.read(uploadFlowProvider)!;
      expect(restored.status, JobStatus.paid);
      expect(restored.toJson(), paidJob.toJson());
      await second
          .read(uploadFlowProvider.notifier)
          .runProcessing(unit: Duration.zero);

      expect(second.read(creditsProvider), 4);
      final decks = await second.read(decksProvider.future);
      expect(decks.map((d) => d.title), ['Mi Libro Favorito']);

      expect((await relaunch(second)).read(uploadFlowProvider), isNull);
    });

    test('does not add the deck twice if it was already saved', () async {
      final first = await _container({'defaultTargetLanguage': 'de'});
      final notifier = first.read(uploadFlowProvider.notifier)..start(_book);
      await notifier.confirm();
      final prefs = first.read(sharedPreferencesProvider);
      final saved = prefs.getString('paidJob')!;
      await notifier.runProcessing(unit: Duration.zero);
      // Closed after the deck was saved but before the job was cleared.
      await prefs.setString('paidJob', saved);

      final second = await relaunch(first);
      await second
          .read(uploadFlowProvider.notifier)
          .runProcessing(unit: Duration.zero);

      expect(await second.read(decksProvider.future), hasLength(1));
    });

    test('an unpaid quote is not resumed', () async {
      final first = await _container(
          {'creditBalance': 0, 'defaultTargetLanguage': 'de'});
      final notifier = first.read(uploadFlowProvider.notifier)..start(_book);
      expect(await notifier.confirm(), isFalse);

      expect((await relaunch(first)).read(uploadFlowProvider), isNull);
    });
  });
}
