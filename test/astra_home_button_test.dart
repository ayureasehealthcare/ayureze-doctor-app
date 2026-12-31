// Home's Astra AI button stays a small round button at the corner, so it
// no longer sits on the Earnings block's label like the wide pill did.
import 'package:doctro/widgets/astra_home_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('round, corner-sized, named for screen readers', (t) async {
    var opened = 0;
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: const SizedBox.expand(),
        floatingActionButton: AstraHomeButton(onPressed: () => opened++),
      ),
    ));
    final button = find.byKey(const ValueKey('astra-home-button'));
    final size = t.getSize(button);
    expect(size.width, lessThanOrEqualTo(64));
    expect(size.height, lessThanOrEqualTo(64));
    expect(find.text('Astra AI'), findsNothing);
    expect(find.byTooltip('Astra AI'), findsOneWidget);
    await t.tap(button);
    expect(opened, 1);
  });
}
