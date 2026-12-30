import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_memory_cards/main.dart' as app;
import 'package:my_memory_cards/widgets/flip_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Drives the real app (real bundled sample deck) through the core study
/// loop: home → deck → chapter → flip → swipe-known ×8 → summary → progress.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('full study loop on the bundled sample deck', (tester) async {
    // Decks and progress persist, so start from a fresh install state.
    await (await SharedPreferences.getInstance()).clear();
    await app.main();
    await tester.pumpAndSettle();

    // Home: sample deck with language pair and chapter count.
    expect(find.text("Alice's Adventures in Wonderland"), findsOneWidget);
    expect(find.textContaining('EN → DE'), findsOneWidget);
    expect(find.textContaining('3 chapters'), findsOneWidget);

    await tester.tap(find.text("Alice's Adventures in Wonderland"));
    await tester.pumpAndSettle();

    // Deck screen: three chapters, none studied yet.
    expect(find.text('Down the Rabbit-Hole'), findsOneWidget);
    expect(find.text('The Pool of Tears'), findsOneWidget);
    expect(find.text('A Caucus-Race and a Long Tale'), findsOneWidget);
    expect(find.text('0 / 8'), findsNWidgets(3));

    await tester.tap(find.text('Down the Rabbit-Hole'));
    await tester.pumpAndSettle();

    // First card front, flip to back, flip back to front.
    expect(find.text('bank'), findsOneWidget);
    await tester.tap(find.byType(FlipCard));
    await tester.pumpAndSettle();
    expect(find.text('das Ufer'), findsOneWidget);
    await tester.tap(find.byType(FlipCard));
    await tester.pumpAndSettle();
    expect(find.text('bank'), findsOneWidget);

    // Swipe all 8 cards right (known).
    for (var i = 0; i < 8; i++) {
      await tester.fling(
          find.byType(Dismissible), const Offset(400, 0), 800);
      await tester.pumpAndSettle();
    }

    expect(find.text('8 new words known'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Back on the deck screen with updated progress.
    expect(find.text('8 / 8'), findsOneWidget);
    expect(find.text('No new words'), findsOneWidget);
  });
}
