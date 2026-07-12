import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/deck_repository.dart';
import 'package:my_memory_cards/models/deck.dart';
import 'package:my_memory_cards/providers/providers.dart';

Flashcard _card(String id, String chapterId, int chapterIndex, int order,
        {CardStatus status = CardStatus.newCard}) =>
    Flashcard(
      id: id,
      chapterId: chapterId,
      chapterIndex: chapterIndex,
      word: 'word-$id',
      lemma: 'word-$id',
      pos: 'noun',
      difficulty: 2,
      translation: 'wort-$id',
      definition: 'def-$id',
      sentence: 'A sentence with word-$id.',
      sentenceTranslation: 'Ein Satz mit wort-$id.',
      status: status,
      order: order,
    );

Deck _testDeck() => Deck(
      id: 'd1',
      title: 'Test Book',
      sourceLanguage: 'en',
      targetLanguage: 'de',
      isRTLSource: false,
      normalizedPages: 10,
      chapters: [
        Chapter(id: 'ch-1', index: 0, title: 'One', cards: [
          _card('a', 'ch-1', 0, 0),
          _card('b', 'ch-1', 0, 1),
          _card('c', 'ch-1', 0, 2, status: CardStatus.known),
        ]),
        Chapter(id: 'ch-2', index: 1, title: 'Two', cards: [
          _card('d', 'ch-2', 1, 0),
        ]),
      ],
    );

Future<(ProviderContainer, ProviderSubscription<StudySessionState>)> _start(
    {String? chapterId}) async {
  final container = ProviderContainer(overrides: [
    deckRepositoryProvider.overrideWithValue(MockDeckRepository.withDecks([_testDeck()])),
  ]);
  addTearDown(container.dispose);
  await container.read(decksProvider.future);
  final key = (deckId: 'd1', chapterId: chapterId);
  final sub = container.listen(studySessionProvider(key), (_, _) {});
  return (container, sub);
}

void main() {
  test('single-chapter session queues only new cards, in order', () async {
    final (_, sub) = await _start(chapterId: 'ch-1');
    final state = sub.read();

    expect(state.phase, SessionPhase.studying);
    expect(state.currentChapter.id, 'ch-1');
    expect([for (final c in state.queue) c.id], ['a', 'b']);
  });

  test('markAgain moves the current card to the end of the queue', () async {
    final (container, sub) = await _start(chapterId: 'ch-1');
    final key = (deckId: 'd1', chapterId: 'ch-1');

    container.read(studySessionProvider(key).notifier).markAgain();

    expect([for (final c in sub.read().queue) c.id], ['b', 'a']);
    expect(sub.read().phase, SessionPhase.studying);
  });

  test('markKnown persists the status and advances the queue', () async {
    final (container, sub) = await _start(chapterId: 'ch-1');
    final key = (deckId: 'd1', chapterId: 'ch-1');

    await container.read(studySessionProvider(key).notifier).markKnown();

    expect([for (final c in sub.read().queue) c.id], ['b']);
    expect(sub.read().knownThisChapter, 1);
    final decks = await container.read(decksProvider.future);
    expect(decks.first.chapters.first.knownCount, 2);
  });

  test('finishing all cards in a chapter shows the chapter summary',
      () async {
    final (container, sub) = await _start(chapterId: 'ch-1');
    final key = (deckId: 'd1', chapterId: 'ch-1');
    final notifier = container.read(studySessionProvider(key).notifier);

    await notifier.markKnown();
    await notifier.markKnown();

    expect(sub.read().phase, SessionPhase.chapterSummary);
    expect(sub.read().knownThisChapter, 2);
  });

  test('single-chapter session finishes after the summary', () async {
    final (container, sub) = await _start(chapterId: 'ch-1');
    final key = (deckId: 'd1', chapterId: 'ch-1');
    final notifier = container.read(studySessionProvider(key).notifier);

    await notifier.markKnown();
    await notifier.markKnown();
    notifier.continueToNextChapter();

    expect(sub.read().phase, SessionPhase.finished);
  });

  test('whole-book session walks chapters in order', () async {
    final (container, sub) = await _start();
    final key = (deckId: 'd1', chapterId: null);
    final notifier = container.read(studySessionProvider(key).notifier);

    expect(sub.read().currentChapter.id, 'ch-1');
    expect(sub.read().nextChapter?.id, 'ch-2');

    await notifier.markKnown();
    await notifier.markKnown();
    expect(sub.read().phase, SessionPhase.chapterSummary);

    notifier.continueToNextChapter();
    expect(sub.read().phase, SessionPhase.studying);
    expect(sub.read().currentChapter.id, 'ch-2');
    expect([for (final c in sub.read().queue) c.id], ['d']);

    await notifier.markKnown();
    expect(sub.read().phase, SessionPhase.chapterSummary);
    notifier.continueToNextChapter();
    expect(sub.read().phase, SessionPhase.finished);
  });

  test('a chapter with no new cards starts at its summary', () async {
    final container = ProviderContainer(overrides: [
      deckRepositoryProvider.overrideWithValue(MockDeckRepository.withDecks([
        Deck(
          id: 'd1',
          title: 'Test Book',
          sourceLanguage: 'en',
          targetLanguage: 'de',
          isRTLSource: false,
          normalizedPages: 10,
          chapters: [
            Chapter(id: 'ch-1', index: 0, title: 'One', cards: [
              _card('a', 'ch-1', 0, 0, status: CardStatus.known),
            ]),
          ],
        ),
      ])),
    ]);
    addTearDown(container.dispose);
    await container.read(decksProvider.future);
    final key = (deckId: 'd1', chapterId: 'ch-1');
    final sub = container.listen(studySessionProvider(key), (_, _) {});

    expect(sub.read().phase, SessionPhase.chapterSummary);
    expect(sub.read().knownThisChapter, 0);
  });
}
