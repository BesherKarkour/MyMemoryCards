import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/deck_repository.dart';
import 'package:my_memory_cards/models/deck.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MockDeckRepository', () {
    test('loads the bundled sample deck from assets', () async {
      final repo = MockDeckRepository();
      final decks = await repo.loadDecks();

      expect(decks, hasLength(1));
      final deck = decks.first;
      expect(deck.sourceLanguage, 'en');
      expect(deck.targetLanguage, 'de');
      expect(deck.chapters, hasLength(3));
      expect(deck.cardCount, 24);
      expect(deck.knownCount, 0);
    });

    test('setCardStatus marks a card known and updates counts', () async {
      final repo = MockDeckRepository();
      final decks = await repo.loadDecks();
      final deck = decks.first;
      final card = deck.chapters.first.cards.first;

      await repo.setCardStatus(deck.id, card.id, CardStatus.known);

      final reloaded = (await repo.loadDecks()).first;
      expect(reloaded.chapters.first.cards.first.status, CardStatus.known);
      expect(reloaded.chapters.first.knownCount, 1);
      expect(reloaded.knownCount, 1);
    });
  });
}
