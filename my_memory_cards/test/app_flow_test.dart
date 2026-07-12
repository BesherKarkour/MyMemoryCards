import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/deck_repository.dart';
import 'package:my_memory_cards/main.dart';
import 'package:my_memory_cards/models/deck.dart';
import 'package:my_memory_cards/providers/providers.dart';
import 'package:my_memory_cards/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Future<void> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deckRepositoryProvider
            .overrideWithValue(MockDeckRepository.withDecks([_testDeck()])),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MyMemoryCardsApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openDeck(WidgetTester tester) async {
  await _pumpApp(tester);
  await tester.tap(find.text('Test Book'));
  await tester.pumpAndSettle();
}

Future<void> _swipeRight(WidgetTester tester) async {
  await tester.fling(find.byType(Dismissible), const Offset(400, 0), 800);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home lists the deck with language pair and progress',
      (tester) async {
    await _pumpApp(tester);

    expect(find.text('Test Book'), findsOneWidget);
    expect(find.textContaining('EN → DE'), findsOneWidget);
    expect(find.textContaining('2 chapters'), findsOneWidget);
  });

  testWidgets('deck screen shows ordered chapters with progress and actions',
      (tester) async {
    await _openDeck(tester);

    expect(find.text('One'), findsOneWidget);
    expect(find.text('Two'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.text('0 / 1'), findsOneWidget);
    expect(find.text('Study whole book'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets(
      'studying a chapter: swipe right = known, left keeps the card, '
      'summary and progress update', (tester) async {
    await _openDeck(tester);
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();

    expect(find.text('word-a'), findsOneWidget);

    await _swipeRight(tester);
    expect(find.text('word-b'), findsOneWidget);

    // Last remaining card cannot be swiped away to the left.
    await tester.fling(find.byType(Dismissible), const Offset(-400, 0), 800);
    await tester.pumpAndSettle();
    expect(find.text('word-b'), findsOneWidget);

    await _swipeRight(tester);
    expect(find.text('2 new words known'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
  });

  testWidgets('study whole book walks chapters in order', (tester) async {
    await _openDeck(tester);
    await tester.tap(find.text('Study whole book'));
    await tester.pumpAndSettle();

    expect(find.text('word-a'), findsOneWidget);
    await _swipeRight(tester);
    await _swipeRight(tester);

    expect(find.text('2 new words known'), findsOneWidget);
    await tester.tap(find.text('Next: Two'));
    await tester.pumpAndSettle();

    expect(find.text('word-d'), findsOneWidget);
    await _swipeRight(tester);
    expect(find.text('1 new word known'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Study whole book'), findsOneWidget);
  });
}
