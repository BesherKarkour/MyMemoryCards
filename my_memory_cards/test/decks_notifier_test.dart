import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/deck_repository.dart';
import 'package:my_memory_cards/models/deck.dart';
import 'package:my_memory_cards/providers/providers.dart';

Deck _deck(String id) => Deck(
      id: id,
      title: 'Test Deck',
      sourceLanguage: 'es',
      targetLanguage: 'de',
      isRTLSource: false,
      normalizedPages: 10,
      chapters: const [],
    );

void main() {
  test('DecksNotifier.addDeck stores the deck and refreshes the list',
      () async {
    final container = ProviderContainer(overrides: [
      deckRepositoryProvider
          .overrideWithValue(MockDeckRepository.withDecks([_deck('deck-a')])),
    ]);
    addTearDown(container.dispose);
    await container.read(decksProvider.future);

    await container.read(decksProvider.notifier).addDeck(_deck('deck-b'));

    final decks = await container.read(decksProvider.future);
    expect(decks.map((d) => d.id), ['deck-a', 'deck-b']);
  });
}
