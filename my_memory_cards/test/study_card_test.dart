import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/models/deck.dart';
import 'package:my_memory_cards/providers/settings_providers.dart';
import 'package:my_memory_cards/theme/card_designs.dart';
import 'package:my_memory_cards/widgets/flip_card.dart';
import 'package:my_memory_cards/widgets/study_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _card = Flashcard(
  id: 'c1',
  chapterId: 'ch-1',
  chapterIndex: 0,
  word: 'bank',
  lemma: 'bank',
  pos: 'noun',
  difficulty: 3,
  translation: 'das Ufer',
  definition: 'flaches Land am Fluss',
  sentence: 'She sat on the bank.',
  sentenceTranslation: 'Sie saß am Ufer.',
  status: CardStatus.newCard,
  order: 0,
);

Future<Widget> _wrap(Widget child,
    {Map<String, Object> prefsValues = const {}}) async {
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 340, height: 440, child: child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the front (word + sentence) face-up initially',
      (tester) async {
    await tester.pumpWidget(await _wrap(const StudyCard(card: _card)));

    expect(find.text('bank'), findsOneWidget);
    expect(find.text('She sat on the bank.'), findsOneWidget);
    expect(find.text('das Ufer'), findsNothing);
    expect(find.text('Sie saß am Ufer.'), findsNothing);
  });

  testWidgets('tap flips to the back (translation, definition, sentence)',
      (tester) async {
    await tester.pumpWidget(await _wrap(const StudyCard(card: _card)));

    await tester.tap(find.byType(FlipCard));
    await tester.pumpAndSettle();

    expect(find.text('das Ufer'), findsOneWidget);
    expect(find.text('flaches Land am Fluss'), findsOneWidget);
    expect(find.text('Sie saß am Ufer.'), findsOneWidget);
    expect(find.text('She sat on the bank.'), findsNothing);
  });

  testWidgets('tapping again flips back to the front', (tester) async {
    await tester.pumpWidget(await _wrap(const StudyCard(card: _card)));

    await tester.tap(find.byType(FlipCard));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FlipCard));
    await tester.pumpAndSettle();

    expect(find.text('bank'), findsOneWidget);
    expect(find.text('das Ufer'), findsNothing);
  });

  testWidgets('uses the design selected in settings', (tester) async {
    await tester.pumpWidget(await _wrap(
      const StudyCard(card: _card),
      prefsValues: {'cardDesign': 'moonlight'},
    ));

    final word = tester.widget<Text>(find.text('bank'));
    expect(word.style?.color, CardDesignSpec.moonlight.wordColor);
  });

  testWidgets('defaults to Sunny Dots when nothing is stored', (tester) async {
    await tester.pumpWidget(await _wrap(const StudyCard(card: _card)));

    final word = tester.widget<Text>(find.text('bank'));
    expect(word.style?.color, CardDesignSpec.sunnyDots.wordColor);
  });
}
