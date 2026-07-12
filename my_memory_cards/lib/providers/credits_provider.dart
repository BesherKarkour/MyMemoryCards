import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'settings_providers.dart';

/// Mock credit balance (plan §9). Persisted locally until the payments slice
/// replaces this with server-verified IAP credits.
final creditsProvider =
    NotifierProvider<CreditsNotifier, int>(CreditsNotifier.new);

class CreditsNotifier extends Notifier<int> {
  static const _prefsKey = 'creditBalance';
  static const _startingBalance = 5;

  @override
  int build() =>
      ref.watch(sharedPreferencesProvider).getInt(_prefsKey) ??
      _startingBalance;

  /// Mock-atomic check-and-deduct: the real product does this in a Firestore
  /// transaction (plan §5.1 step 4).
  Future<bool> spend(int amount) async {
    if (state < amount) return false;
    state -= amount;
    await ref.read(sharedPreferencesProvider).setInt(_prefsKey, state);
    return true;
  }

  Future<void> add(int amount) async {
    state += amount;
    await ref.read(sharedPreferencesProvider).setInt(_prefsKey, state);
  }
}
