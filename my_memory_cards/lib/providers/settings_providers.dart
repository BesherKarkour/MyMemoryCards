import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/card_designs.dart';

/// Overridden with the real instance in `main` (and in tests).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope',
  ),
);

final cardDesignProvider =
    NotifierProvider<CardDesignNotifier, CardDesign>(CardDesignNotifier.new);

class CardDesignNotifier extends Notifier<CardDesign> {
  static const _prefsKey = 'cardDesign';

  @override
  CardDesign build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(_prefsKey);
    return CardDesign.values.asNameMap()[stored] ?? CardDesign.sunnyDots;
  }

  Future<void> select(CardDesign design) async {
    state = design;
    await ref.read(sharedPreferencesProvider).setString(_prefsKey, design.name);
  }
}
