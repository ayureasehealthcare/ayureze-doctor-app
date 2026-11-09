import 'package:doctro/widgets/pre_visit_summary.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notes carry the visit and intake, not names or empty values', () {
    final notes = previsitNotes(
      age: 34,
      visitFor: 'Acidity',
      illness: 'Burning after meals',
      drugEffect: '',
      note: null,
      intake: {
        'structured_data': {
          'primary_complaint': 'acidity',
          'duration': '2 weeks',
          'severity_clues': 'Not specified',
          'medicines': ['antacid'],
        }
      },
    );
    expect(notes, contains('Age: 34'));
    expect(notes, contains('Illness information: Burning after meals'));
    expect(notes, contains('Intake duration: 2 weeks'));
    expect(notes, contains('Intake medicines: antacid'));
    expect(notes, isNot(contains('Not specified')));
    expect(notes, isNot(contains('Medicine reactions')));
  });

  test('summary lines from text or from fields', () {
    expect(summaryLines({'summary': 'Acidity for 2 weeks.'}).single.value,
        'Acidity for 2 weeks.');
    final lines = summaryLines({
      'success': true,
      'chief_complaint': 'acidity',
      'red_flags': ['none'],
    });
    expect(lines.map((e) => e.key), ['Chief complaint', 'Red flags']);
  });

  testWidgets('the card asks Swastu with the notes and shows the summary',
      (tester) async {
    String? sent;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PreVisitSummaryCard(
          notes: 'Age: 34',
          summarise: (n) async {
            sent = n;
            return {'summary': 'Short summary'};
          },
        ),
      ),
    ));
    await tester.tap(find.text('Prepare summary'));
    await tester.pumpAndSettle();
    expect(sent, 'Age: 34');
    expect(find.textContaining('Short summary'), findsOneWidget);
  });
}
