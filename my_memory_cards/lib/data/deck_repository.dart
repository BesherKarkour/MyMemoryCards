import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/deck.dart';

abstract class DeckRepository {
  Future<List<Deck>> loadDecks();

  Future<void> addDeck(Deck deck);

  Future<void> setCardStatus(String deckId, String cardId, CardStatus status);
}

/// The sample decks shipped with the app.
Future<List<Deck>> loadBundledDecks() async {
  final raw = await rootBundle.loadString('assets/sample_deck.json');
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return [
    for (final deck in json['decks'] as List)
      Deck.fromJson(deck as Map<String, dynamic>),
  ];
}

/// In-memory repository for tests; nothing survives a restart. The app uses
/// `LocalDeckRepository`.
class MockDeckRepository implements DeckRepository {
  MockDeckRepository();

  /// Repository pre-seeded with decks instead of the bundled asset (tests).
  MockDeckRepository.withDecks(List<Deck> decks) : _decks = decks;

  List<Deck>? _decks;

  Future<List<Deck>> _ensureLoaded() async =>
      _decks ??= await loadBundledDecks();

  @override
  Future<List<Deck>> loadDecks() => _ensureLoaded();

  @override
  Future<void> addDeck(Deck deck) async {
    _decks = [...await _ensureLoaded(), deck];
  }

  @override
  Future<void> setCardStatus(
    String deckId,
    String cardId,
    CardStatus status,
  ) async {
    final decks = await _ensureLoaded();
    _decks = [
      for (final deck in decks)
        deck.id == deckId ? deck.withCardStatuses({cardId: status}) : deck,
    ];
  }
}
