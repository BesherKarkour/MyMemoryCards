import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/deck_repository.dart';
import 'package:my_memory_cards/data/fake_book_analyzer.dart';
import 'package:my_memory_cards/main.dart';
import 'package:my_memory_cards/models/language.dart';
import 'package:my_memory_cards/models/upload_job.dart';
import 'package:my_memory_cards/providers/providers.dart';
import 'package:my_memory_cards/providers/settings_providers.dart';
import 'package:my_memory_cards/providers/upload_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 400 KB -> 8 pages -> 1 credit; language detection is deterministic, so the
// tests derive the expected source language from the analyzer itself.
const _bookName = 'mi_libro_favorito.pdf';
const _book = PickedBook(fileName: _bookName, sizeBytes: 400000);
final _detected =
    (analyzeBook(_bookName, 400000) as AnalysisSuccess).detectedLanguage;
final _target = _detected == AppLanguage.de ? AppLanguage.fr : AppLanguage.de;

class _PickerStub {
  PickedBook? next = _book;
}

final _picker = _PickerStub();

Future<void> _pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefsValues = const {},
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefsValues);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deckRepositoryProvider
            .overrideWithValue(MockDeckRepository.withDecks([])),
        sharedPreferencesProvider.overrideWithValue(prefs),
        filePickerProvider.overrideWithValue(() async => _picker.next),
      ],
      child: const MyMemoryCardsApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openQuote(WidgetTester tester) async {
  await tester.tap(find.text('Add book'));
  await tester.pumpAndSettle();
}

Future<void> _selectLanguage(
    WidgetTester tester, Key dropdownKey, AppLanguage language) async {
  await tester.tap(find.byKey(dropdownKey));
  await tester.pumpAndSettle();
  await tester.tap(find.text(language.displayName).last);
  await tester.pumpAndSettle();
}

/// Drives the processing screen without pumpAndSettle (the stage spinner
/// animates forever).
Future<void> _pumpThroughProcessing(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  expect(find.text('Analyzing'), findsOneWidget);

  await tester.pump(const Duration(seconds: 2));
  expect(find.textContaining('Generating chapter'), findsOneWidget);

  await tester.pump(const Duration(seconds: 5));
  await tester.pump();
  expect(find.text('Open deck'), findsOneWidget);
}

void main() {
  setUp(() => _picker.next = _book);

  testWidgets('happy path: pick, quote, pay, process, study the new deck',
      (tester) async {
    await _pumpApp(tester);
    expect(find.text('5'), findsOneWidget); // credit badge

    await _openQuote(tester);

    expect(find.text('Mi Libro Favorito'), findsOneWidget);
    expect(find.textContaining('8 pages'), findsOneWidget);
    expect(find.text(_detected.displayName), findsOneWidget);
    expect(find.textContaining('minimum 1 credit'), findsOneWidget);
    expect(find.textContaining('Your balance: 5 credits'), findsOneWidget);

    await _selectLanguage(
        tester, const Key('targetLanguage'), _target);
    await tester.tap(find.textContaining('Confirm & pay'));
    await _pumpThroughProcessing(tester);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Mi Libro Favorito'), findsOneWidget);
    expect(
      find.textContaining(
          '${_detected.code.toUpperCase()} → ${_target.code.toUpperCase()}'),
      findsOneWidget,
    );
    expect(find.text('4'), findsOneWidget); // one credit spent

    await tester.tap(find.text('Mi Libro Favorito'));
    await tester.pumpAndSettle();
    expect(find.text('Study whole book'), findsOneWidget);
  });

  testWidgets('source == target blocks the confirm button (plan L3)',
      (tester) async {
    await _pumpApp(tester);
    await _openQuote(tester);

    await _selectLanguage(
        tester, const Key('targetLanguage'), _detected);

    expect(find.textContaining('already in'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.textContaining('Confirm & pay'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('insufficient credits route through the store and back',
      (tester) async {
    await _pumpApp(tester, prefsValues: {'creditBalance': 0});
    await _openQuote(tester);

    await _selectLanguage(tester, const Key('targetLanguage'), _target);
    await tester.tap(find.textContaining('Confirm & pay'));
    await tester.pumpAndSettle();

    expect(find.text('Credit store'), findsOneWidget);
    await tester.tap(find.text('€2.99'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('3 credits added'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('Your balance: 3 credits'), findsOneWidget);

    await tester.tap(find.textContaining('Confirm & pay'));
    await _pumpThroughProcessing(tester);
  });

  testWidgets('unsupported and oversized files are rejected at the picker',
      (tester) async {
    await _pumpApp(tester);

    _picker.next = const PickedBook(fileName: 'notes.txt', sizeBytes: 400000);
    await _openQuote(tester);
    expect(find.textContaining('Only PDF, EPUB and DOCX'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    _picker.next =
        const PickedBook(fileName: 'huge.pdf', sizeBytes: 60 * 1024 * 1024);
    await _openQuote(tester);
    expect(find.textContaining('larger than 50 MB'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Add book'), findsOneWidget); // still home, no quote
  });

  testWidgets('mock analysis rejections show the reason (plan D1)',
      (tester) async {
    await _pumpApp(tester);

    _picker.next =
        const PickedBook(fileName: 'scan_of_book.pdf', sizeBytes: 400000);
    await _openQuote(tester);

    expect(find.textContaining('scan'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Add book'), findsOneWidget);
  });

  testWidgets('cancelling the picker does nothing', (tester) async {
    await _pumpApp(tester);

    _picker.next = null;
    await _openQuote(tester);

    expect(find.text('Add book'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a paid book left unfinished resumes on launch', (tester) async {
    final job = UploadJob(
      id: 'job-1',
      fileName: _bookName,
      sizeBytes: 400000,
      title: 'Mi Libro Favorito',
      sourceLanguage: _detected,
      targetLanguage: _target,
      normalizedPages: 8,
      chapterTitles: const ['Full book'],
      status: JobStatus.paid,
    );
    SharedPreferences.setMockInitialValues(
        {'creditBalance': 4, 'paidJob': jsonEncode(job.toJson())});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deckRepositoryProvider
              .overrideWithValue(MockDeckRepository.withDecks([])),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MyMemoryCardsApp(),
      ),
    );
    await _pumpThroughProcessing(tester);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Mi Libro Favorito'), findsOneWidget);
    expect(find.text('4'), findsOneWidget); // not charged again
  });
}
