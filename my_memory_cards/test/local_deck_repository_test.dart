import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/fake_card_generator.dart';
import 'package:my_memory_cards/data/local_deck_repository.dart';
import 'package:my_memory_cards/models/deck.dart';
import 'package:my_memory_cards/models/language.dart';
import 'package:my_memory_cards/models/upload_job.dart';
import 'package:my_memory_cards/providers/providers.dart';
import 'package:my_memory_cards/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Deck _book(String id) => generateFakeDeck(
      const UploadJob(
        id: 'job',
        fileName: 'my_book.pdf',
        sizeBytes: 400000,
        title: 'My Book',
        sourceLanguage: AppLanguage.ar,
        targetLanguage: AppLanguage.de,
        normalizedPages: 8,
        chapterTitles: ['One', 'Two'],
        status: JobStatus.filtering,
      ),
      deckId: id,
    );

/// A repository that sees only what was written to storage, as after an app
/// restart.
Future<LocalDeckRepository> _restart() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  return LocalDeckRepository(prefs);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a fresh install has only the bundled sample deck', () async {
    final decks = await (await _restart()).loadDecks();
    expect(decks.map((d) => d.id), ['deck-alice-en-de']);
    expect(decks.single.knownCount, 0);
  });

  test('added decks survive a restart unchanged and in order', () async {
    final repo = await _restart();
    await repo.addDeck(_book('a'));
    await repo.addDeck(_book('b'));

    final decks = await (await _restart()).loadDecks();
    expect(decks.map((d) => d.id), ['deck-alice-en-de', 'a', 'b']);
    expect(decks[1].toJson(), _book('a').toJson());
    expect(decks[1].chapters[1].cards.first.chapterId,
        _book('a').chapters[1].id);
    expect(decks[1].chapters[1].cards.first.chapterIndex, 1);
  });

  test('progress survives a restart for sample and added decks', () async {
    final repo = await _restart();
    await repo.addDeck(_book('a'));
    final cardId = _book('a').chapters.first.cards.first.id;
    // Not awaited one by one: fast swipes overlap.
    await Future.wait([
      repo.setCardStatus('deck-alice-en-de', 'c-1-01', CardStatus.known),
      repo.setCardStatus('deck-alice-en-de', 'c-1-02', CardStatus.known),
      repo.setCardStatus('a', cardId, CardStatus.known),
    ]);

    final decks = await (await _restart()).loadDecks();
    expect(decks[0].knownCount, 2);
    expect(decks[1].knownCount, 1);
    expect(decks[1].chapters.first.cards.first.status, CardStatus.known);
  });

  test('unreadable saved data does not hide the other decks', () async {
    final repo = await _restart();
    await repo.addDeck(_book('bad'));
    await repo.addDeck(_book('good'));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('deck:bad', '{broken');
    await prefs.setString('deckProgress:good', '{broken');

    final decks = await (await _restart()).loadDecks();
    expect(decks.map((d) => d.id), ['deck-alice-en-de', 'good']);
  });

  test('the app itself reads and writes saved decks', () async {
    final prefs = await SharedPreferences.getInstance();
    ProviderContainer launch() {
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      return container;
    }

    final first = launch();
    await first.read(decksProvider.future);
    await first.read(decksProvider.notifier).addDeck(_book('a'));
    await first
        .read(decksProvider.notifier)
        .setCardStatus('deck-alice-en-de', 'c-1-01', CardStatus.known);

    final decks = await launch().read(decksProvider.future);
    expect(decks.map((d) => d.title), contains('My Book'));
    expect(decks.first.knownCount, 1);
  });
}
