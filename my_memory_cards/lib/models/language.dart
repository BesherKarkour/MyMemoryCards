import 'dart:ui';

/// Launch allowlist of supported languages (plan §14 decision: start with 13,
/// expand via Remote Config in a later slice).
enum AppLanguage {
  en('en', 'English'),
  es('es', 'Spanish'),
  fr('fr', 'French'),
  it('it', 'Italian'),
  de('de', 'German'),
  pt('pt', 'Portuguese'),
  nl('nl', 'Dutch'),
  tr('tr', 'Turkish'),
  ru('ru', 'Russian'),
  ja('ja', 'Japanese'),
  zh('zh', 'Chinese'),
  ko('ko', 'Korean'),
  ar('ar', 'Arabic', isRTL: true);

  const AppLanguage(this.code, this.displayName, {this.isRTL = false});

  /// ISO 639-1 code, as stored on [Deck.sourceLanguage]/[Deck.targetLanguage].
  final String code;
  final String displayName;
  final bool isRTL;

  /// Null for codes outside the allowlist (plan L4).
  static AppLanguage? fromCode(String code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }

  /// The locale is only a pre-filled default, always shown and editable
  /// before use (plan L7).
  static AppLanguage fromLocale(Locale locale) =>
      fromCode(locale.languageCode) ?? AppLanguage.en;
}
