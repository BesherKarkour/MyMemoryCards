import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/providers/settings_providers.dart';
import 'package:my_memory_cards/screens/settings_screen.dart';
import 'package:my_memory_cards/theme/card_designs.dart';
import 'package:my_memory_cards/widgets/design_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _prefs(
    [Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  test('cardDesignProvider defaults to Sunny Dots', () async {
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(await _prefs())],
    );
    addTearDown(container.dispose);

    expect(container.read(cardDesignProvider), CardDesign.sunnyDots);
  });

  test('cardDesignProvider reads the stored design on startup', () async {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider
            .overrideWithValue(await _prefs({'cardDesign': 'oceanScales'})),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(cardDesignProvider), CardDesign.oceanScales);
  });

  test('selecting a design persists it', () async {
    final prefs = await _prefs();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    await container
        .read(cardDesignProvider.notifier)
        .select(CardDesign.moonlight);

    expect(container.read(cardDesignProvider), CardDesign.moonlight);
    expect(prefs.getString('cardDesign'), 'moonlight');
  });

  testWidgets('settings screen lists all five designs and selects on tap',
      (tester) async {
    // Tall viewport so all five design tiles are laid out at once.
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = await _prefs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );

    for (final design in CardDesign.values) {
      expect(find.text(design.spec.name), findsOneWidget);
    }
    // Back + front preview per design.
    expect(find.byType(DesignPreviewCard), findsNWidgets(10));

    await tester.tap(find.text('Moonlight'));
    await tester.pumpAndSettle();

    expect(prefs.getString('cardDesign'), 'moonlight');
  });

  testWidgets('settings screen changes the default translation language',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final prefs = await _prefs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );

    expect(find.text('Translation language'), findsOneWidget);

    await tester.tap(find.byKey(const Key('defaultTargetLanguage')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turkish').last);
    await tester.pumpAndSettle();

    expect(prefs.getString('defaultTargetLanguage'), 'tr');
  });
}
