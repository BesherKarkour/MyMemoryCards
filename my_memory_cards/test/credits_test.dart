import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/models/language.dart';
import 'package:my_memory_cards/providers/credits_provider.dart';
import 'package:my_memory_cards/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _prefs(
    [Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

ProviderContainer _container(SharedPreferences prefs) {
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('creditsProvider', () {
    test('new users start with 5 credits', () async {
      final container = _container(await _prefs());
      expect(container.read(creditsProvider), 5);
    });

    test('reads the stored balance on startup', () async {
      final container = _container(await _prefs({'creditBalance': 12}));
      expect(container.read(creditsProvider), 12);
    });

    test('spend deducts and persists when the balance covers it', () async {
      final prefs = await _prefs({'creditBalance': 7});
      final container = _container(prefs);

      final ok = await container.read(creditsProvider.notifier).spend(7);

      expect(ok, isTrue);
      expect(container.read(creditsProvider), 0);
      expect(prefs.getInt('creditBalance'), 0);
    });

    test('spend refuses and leaves the balance untouched when short', () async {
      final prefs = await _prefs({'creditBalance': 2});
      final container = _container(prefs);

      final ok = await container.read(creditsProvider.notifier).spend(3);

      expect(ok, isFalse);
      expect(container.read(creditsProvider), 2);
      expect(prefs.getInt('creditBalance'), 2);
    });

    test('add increases and persists the balance', () async {
      final prefs = await _prefs({'creditBalance': 1});
      final container = _container(prefs);

      await container.read(creditsProvider.notifier).add(10);

      expect(container.read(creditsProvider), 11);
      expect(prefs.getInt('creditBalance'), 11);
    });
  });

  group('defaultTargetLanguageProvider', () {
    test('defaults to the platform locale language (en in tests)', () async {
      final container = _container(await _prefs());
      expect(container.read(defaultTargetLanguageProvider), AppLanguage.en);
    });

    test('reads the stored language code on startup', () async {
      final container =
          _container(await _prefs({'defaultTargetLanguage': 'tr'}));
      expect(container.read(defaultTargetLanguageProvider), AppLanguage.tr);
    });

    test('ignores stored codes that left the allowlist', () async {
      final container =
          _container(await _prefs({'defaultTargetLanguage': 'xx'}));
      expect(container.read(defaultTargetLanguageProvider), AppLanguage.en);
    });

    test('select persists the language code', () async {
      final prefs = await _prefs();
      final container = _container(prefs);

      await container
          .read(defaultTargetLanguageProvider.notifier)
          .select(AppLanguage.ja);

      expect(container.read(defaultTargetLanguageProvider), AppLanguage.ja);
      expect(prefs.getString('defaultTargetLanguage'), 'ja');
    });
  });
}
