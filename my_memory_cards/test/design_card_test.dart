import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/theme/card_designs.dart';
import 'package:my_memory_cards/widgets/design_card.dart';

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  for (final design in CardDesign.values) {
    testWidgets('${design.spec.name}: back shows the "?" emblem',
        (tester) async {
      await tester
          .pumpWidget(_wrap(DesignPreviewCard(design: design, faceUp: false)));

      expect(find.text('?'), findsOneWidget);
      expect(find.text(design.spec.sampleWord), findsNothing);
    });

    testWidgets('${design.spec.name}: front shows the sample word + ornament',
        (tester) async {
      await tester
          .pumpWidget(_wrap(DesignPreviewCard(design: design, faceUp: true)));

      expect(find.text(design.spec.sampleWord), findsOneWidget);
      expect(find.byType(CardOrnament), findsOneWidget);
      expect(find.text('?'), findsNothing);
    });
  }
}
