import 'dart:math';

/// Plan §9.2: 1 credit ≈ 50 normalized pages, minimum 1 credit (plan D9).
int creditsForPages(int normalizedPages) =>
    max(1, (normalizedPages / 50).ceil());

class CreditPack {
  const CreditPack({required this.credits, required this.priceLabel});

  final int credits;

  /// Fixed store price (plan §9.2); real IAP pricing arrives with the
  /// payments slice.
  final String priceLabel;
}

const creditPacks = [
  CreditPack(credits: 3, priceLabel: '€2.99'),
  CreditPack(credits: 10, priceLabel: '€7.99'),
  CreditPack(credits: 30, priceLabel: '€19.99'),
];
