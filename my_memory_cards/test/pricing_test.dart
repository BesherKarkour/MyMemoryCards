import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/pricing.dart';

void main() {
  group('creditsForPages', () {
    test('short books cost the 1-credit minimum (plan D9)', () {
      expect(creditsForPages(1), 1);
      expect(creditsForPages(49), 1);
      expect(creditsForPages(50), 1);
    });

    test('charges 1 credit per started 50 pages', () {
      expect(creditsForPages(51), 2);
      expect(creditsForPages(100), 2);
      expect(creditsForPages(101), 3);
    });

    test('matches the plan §3 example: 312 pages → 7 credits', () {
      expect(creditsForPages(312), 7);
    });

    test('the 1,000-page cap costs 20 credits', () {
      expect(creditsForPages(1000), 20);
    });
  });

  group('creditPacks', () {
    test('offers the three packs from plan §9.2', () {
      expect(creditPacks, hasLength(3));
      expect(creditPacks[0].credits, 3);
      expect(creditPacks[0].priceLabel, '€2.99');
      expect(creditPacks[1].credits, 10);
      expect(creditPacks[1].priceLabel, '€7.99');
      expect(creditPacks[2].credits, 30);
      expect(creditPacks[2].priceLabel, '€19.99');
    });
  });
}
