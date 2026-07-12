import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/models/language.dart';

void main() {
  group('AppLanguage', () {
    test('allowlist contains exactly the 13 launch languages', () {
      expect(
        AppLanguage.values.map((l) => l.code),
        ['en', 'es', 'fr', 'it', 'de', 'pt', 'nl', 'tr', 'ru', 'ja', 'zh', 'ko', 'ar'],
      );
    });

    test('fromCode resolves supported codes', () {
      expect(AppLanguage.fromCode('de'), AppLanguage.de);
      expect(AppLanguage.fromCode('ar'), AppLanguage.ar);
    });

    test('fromCode returns null for unsupported codes', () {
      expect(AppLanguage.fromCode('xx'), isNull);
      expect(AppLanguage.fromCode(''), isNull);
    });

    test('fromLocale uses the language code and falls back to English', () {
      expect(AppLanguage.fromLocale(const Locale('de', 'DE')), AppLanguage.de);
      expect(AppLanguage.fromLocale(const Locale('sw')), AppLanguage.en);
    });

    test('only Arabic is RTL', () {
      expect(
        AppLanguage.values.where((l) => l.isRTL),
        [AppLanguage.ar],
      );
    });

    test('every language has a display name', () {
      for (final language in AppLanguage.values) {
        expect(language.displayName, isNotEmpty);
      }
    });
  });
}
