import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/deck.dart';

abstract class DeckRepository {
  Future<List<Deck>> loadDecks();

  Future<void> addDeck(Deck deck);

  Future<void> setCardStatus(String deckId, String cardId, CardStatus status);
}

/// In-memory repository backed by the bundled sample deck asset.
/// Status changes are not persisted across restarts; persistence arrives
/// with the Firestore-backed repository in a later slice.
class MockDeckRepository implements DeckRepository {
  MockDeckRepository();

  /// Repository pre-seeded with decks instead of the bundled asset (tests).
  MockDeckRepository.withDecks(List<Deck> decks) : _decks = decks;

  List<Deck>? _decks;

  Future<List<Deck>> _ensureLoaded() async {
    if (_decks case final decks?) return decks;
    final raw = await rootBundle.loadString('assets/sample_deck.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return _decks = [
      for (final deck in json['decks'] as List)
        Deck.fromJson(deck as Map<String, dynamic>),
    ];
  }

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
        if (deck.id != deckId)
          deck
        else
          deck.copyWith(chapters: [
            for (final chapter in deck.chapters)
              chapter.copyWith(cards: [
                for (final card in chapter.cards)
                  if (card.id != cardId) card else card.copyWith(status: status),
              ]),
          ]),
    ];
  }
}
