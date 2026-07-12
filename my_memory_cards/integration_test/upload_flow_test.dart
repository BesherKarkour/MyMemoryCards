import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_memory_cards/main.dart';
import 'package:my_memory_cards/models/upload_job.dart';
import 'package:my_memory_cards/providers/settings_providers.dart';
import 'package:my_memory_cards/providers/upload_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Drives the full mocked upload flow with real timers: add book → quote →
/// pay → processing pipeline → generated deck → study it. Only the native
/// file dialog is stubbed (it cannot be driven from a test).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Deterministic analysis: 400 KB -> 8 pages -> 1 credit, one "Full book"
  // chapter; fnv1a detects Turkish for this name.
  const book = PickedBook(fileName: 'mi_libro_favorito.pdf', sizeBytes: 400000);

  testWidgets('mock upload flow end to end on the real app', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('creditBalance'); // fresh 5-credit balance
    await prefs.setString('defaultTargetLanguage', 'de');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          filePickerProvider.overrideWithValue(() async => book),
        ],
        child: const MyMemoryCardsApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Home: bundled sample deck plus the credit badge.
    expect(find.text('5'), findsOneWidget);

    await tester.tap(find.text('Add book'));
    await tester.pumpAndSettle();

    // Quote screen (plan §10.4).
    expect(find.text('Mi Libro Favorito'), findsOneWidget);
    expect(find.text('Turkish'), findsOneWidget);
    expect(find.text('German'), findsOneWidget);
    expect(find.textContaining('8 pages'), findsOneWidget);
    expect(find.textContaining('Your balance: 5 credits'), findsOneWidget);

    await tester.tap(find.textContaining('Confirm & pay'));
    await tester.pump();

    // Real ~7s pipeline; poll rather than pumpAndSettle (spinners animate).
    await _pumpUntilFound(tester, find.text('Open deck'));

    await tester.tap(find.text('Open deck'));
    await tester.pumpAndSettle();

    // Generated single-chapter deck; study it end to end.
    expect(find.text('Full book'), findsOneWidget);
    await tester.tap(find.text('Study whole book'));
    await tester.pumpAndSettle();

    var swiped = 0;
    while (find.byType(Dismissible).evaluate().isNotEmpty && swiped < 15) {
      await tester.fling(find.byType(Dismissible), const Offset(400, 0), 800);
      await tester.pumpAndSettle();
      swiped++;
    }
    expect(swiped, inInclusiveRange(6, 10));
    expect(find.textContaining('new words known'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Back home via the deck screen: credit spent, new deck listed.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('4'), findsOneWidget);
    expect(find.textContaining('TR → DE'), findsOneWidget);
  });
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Timed out waiting for $finder');
}
