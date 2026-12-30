import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/deck.dart';
import 'deck_repository.dart';

/// Keeps added decks and study progress on the device until the
/// Firestore-backed repository arrives in a later slice.
///
/// Progress is stored apart from deck content, so a swipe rewrites only a
/// small status map, and the bundled sample decks keep their progress while
/// their content still comes from the app itself.
class LocalDeckRepository implements DeckRepository {
  LocalDeckRepository(this._prefs);

  static const _deckIdsKey = 'deckIds';
  static String _deckKey(String deckId) => 'deck:$deckId';
  static String _progressKey(String deckId) => 'deckProgress:$deckId';

  final SharedPreferences _prefs;
  List<Deck>? _decks;

  @override
  Future<List<Deck>> loadDecks() async {
    if (_decks case final decks?) return decks;
    final bundled = await loadBundledDecks();
    // Another call may have finished loading, and changed decks, meanwhile.
    return _decks ??= [
      for (final deck in [...bundled, ..._savedDecks()])
        deck.withCardStatuses(_progress(deck.id)),
    ];
  }

  @override
  Future<void> addDeck(Deck deck) async {
    _decks = [...await loadDecks(), deck];
    // Content before index: an interrupted save never lists a missing deck.
    await _prefs.setString(_deckKey(deck.id), jsonEncode(deck.toJson()));
    await _prefs.setStringList(_deckIdsKey, [..._deckIds, deck.id]);
  }

  @override
  Future<void> setCardStatus(
    String deckId,
    String cardId,
    CardStatus status,
  ) async {
    final decks = await loadDecks();
    _decks = [
      for (final deck in decks)
        deck.id == deckId ? deck.withCardStatuses({cardId: status}) : deck,
    ];
    final progress = {..._progress(deckId), cardId: status};
    await _prefs.setString(
      _progressKey(deckId),
      jsonEncode(progress.map((id, s) => MapEntry(id, s.wireName))),
    );
  }

  List<String> get _deckIds => _prefs.getStringList(_deckIdsKey) ?? const [];

  /// An unreadable deck is skipped, but left in storage, so that it cannot
  /// take the rest of the library down with it.
  List<Deck> _savedDecks() {
    final decks = <Deck>[];
    for (final id in _deckIds) {
      try {
        decks.add(Deck.fromJson(
            jsonDecode(_prefs.getString(_deckKey(id))!)
                as Map<String, dynamic>));
      } catch (error) {
        debugPrint('Skipping unreadable saved deck $id: $error');
      }
    }
    return decks;
  }

  Map<String, CardStatus> _progress(String deckId) {
    final raw = _prefs.getString(_progressKey(deckId));
    if (raw == null) return const {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).map(
          (id, status) => MapEntry(id, CardStatus.fromWire(status as String)));
    } catch (error) {
      debugPrint('Ignoring unreadable progress for deck $deckId: $error');
      return const {};
    }
  }
}
