import 'package:doctro/screens/videoCall/video_Call.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> openCall(WidgetTester tester, VideoCall call) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => call)),
            child: const Text('home'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('home'));
    await tester.pump();
  }

  // A declined call must not set up Agora (no permission prompt, no
  // channel join); it just leaves. Setting up Agora here would throw a
  // MissingPluginException, failing the test.
  testWidgets('declined call (callEnd) leaves without joining',
      (tester) async {
    await openCall(tester, VideoCall(callEnd: true, flag: 'Cut'));
    await tester.pumpAndSettle();
    expect(find.byType(VideoCall), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('flag "Cut" alone also counts as declined', (tester) async {
    await openCall(tester, VideoCall(callEnd: false, flag: 'Cut'));
    await tester.pumpAndSettle();
    expect(find.byType(VideoCall), findsNothing);
  });
}
