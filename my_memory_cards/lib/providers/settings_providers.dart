import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/language.dart';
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

/// Default target language for new books (plan §4). Pre-filled from the
/// platform locale, always shown and editable on the quote screen (plan L7).
/// Existing decks keep their stored language pair (plan L8).
final defaultTargetLanguageProvider =
    NotifierProvider<DefaultTargetLanguageNotifier, AppLanguage>(
  DefaultTargetLanguageNotifier.new,
);

class DefaultTargetLanguageNotifier extends Notifier<AppLanguage> {
  static const _prefsKey = 'defaultTargetLanguage';

  @override
  AppLanguage build() {
    final stored = ref.watch(sharedPreferencesProvider).getString(_prefsKey);
    if (stored != null) {
      final language = AppLanguage.fromCode(stored);
      if (language != null) return language;
    }
    return AppLanguage.fromLocale(PlatformDispatcher.instance.locale);
  }

  Future<void> select(AppLanguage language) async {
    state = language;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_prefsKey, language.code);
  }
}
