// TestMu phone runs 5 and 9 (1-2 Jan 2027), Smart Prescribe's manual form:
// the medicine search was slow, showed the previous query's results (a
// slower, older answer overwrote a newer one), found nothing for longer
// names ("Amrutha Balli", "Aaragwadham"), showed "₹ 0" for search results
// and "₹ ₹32.00" for the list, and its "+" didn't add the medicine.
import 'dart:async';

import 'package:doctro/screens/astra/medicine_search.dart';
import 'package:doctro/screens/astra/prescription_screen.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/services/astra_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const catalogue = [
  {
    'medicine_name': 'Aaragwadham Kashaayam Tabletg 10 nos',
    'shopify_variant_id': '101',
    'price': '₹32.00'
  },
  {
    'medicine_name': 'Amrutha Balli Churna',
    'shopify_variant_id': '102',
    'price': '₹120.00'
  },
  {
    'title': 'Aimil Trima Lip Tablet 60nos',
    'variants': [
      {'id': '103', 'price': '210.00'}
    ]
  },
  {'medicine_name': 'Triphala Churna 100g', 'shopify_variant_id': '104', 'price': 95},
];

List<String> names(List<Map> items) => [for (final m in items) medicineTitle(m)];

void main() {
  group('matching', () {
    test('multi-word and long names match, case and order ignored', () {
      expect(names(filterMedicines(catalogue, 'Amrutha Balli')),
          ['Amrutha Balli Churna']);
      expect(names(filterMedicines(catalogue, 'balli amrutha')),
          ['Amrutha Balli Churna']);
      expect(names(filterMedicines(catalogue, 'AARAGWADHAM')),
          ['Aaragwadham Kashaayam Tabletg 10 nos']);
      expect(names(filterMedicines(catalogue, 'Amrutha Balli Churna')),
          ['Amrutha Balli Churna']);
    });

    test('common spellings of one name meet', () {
      expect(names(filterMedicines(catalogue, 'Aragvadam')),
          ['Aaragwadham Kashaayam Tabletg 10 nos']);
      expect(names(filterMedicines(catalogue, 'amruta')),
          ['Amrutha Balli Churna']);
    });

    test('names starting with the query come first; empty shows all', () {
      expect(names(filterMedicines(catalogue, 'tri')).first,
          'Triphala Churna 100g');
      expect(filterMedicines(catalogue, '  '), hasLength(4));
      expect(filterMedicines(catalogue, 'zzz'), isEmpty);
    });
  });

  group('price', () {
    test('one field for list, search and row; the sign once', () {
      expect(formatRupees(medicinePrice(catalogue[0])), '₹32.00');
      expect(formatRupees(medicinePrice(catalogue[2])), '₹210.00');
      expect(formatRupees(medicinePrice(catalogue[3])), '₹95.00');
      expect(formatRupees('₹ ₹32.00'), '₹32.00');
      expect(formatRupees('Rs. 1,250'), '₹1250.00');
    });

    test('no price is shown as nothing, never "₹ 0"', () {
      expect(formatRupees(null), isNull);
      expect(formatRupees(''), isNull);
      expect(formatRupees('0'), isNull);
      expect(formatRupees(medicinePrice({'title': 'X'})), isNull);
    });

    test('a search result without a price takes the catalogue price', () {
      final merged = mergeMedicineResults(
          const [],
          [
            {'title': 'Aimil Trima Lip Tablet 60nos', 'id': '103'},
            {'medicine_name': 'Elsewhere', 'shopify_variant_id': '999'},
          ],
          catalogue);
      expect(formatRupees(medicinePrice(merged[0])), '₹210.00');
      expect(formatRupees(medicinePrice(merged[1])), isNull);
    });

    test('server results follow local ones without repeats', () {
      final local = filterMedicines(catalogue, 'amrutha');
      final merged = mergeMedicineResults(local, [
        {'medicine_name': 'Amrutha Balli Churna', 'shopify_variant_id': '102'},
        {'medicine_name': 'Amrutharishtam', 'shopify_variant_id': '200'},
      ], catalogue);
      expect(names(merged), ['Amrutha Balli Churna', 'Amrutharishtam']);
    });
  });

  test('only the latest request counts', () {
    final latest = LatestRequest();
    final a = latest.start();
    final b = latest.start();
    expect(latest.isLatest(a), isFalse);
    expect(latest.isLatest(b), isTrue);
    latest.cancelAll();
    expect(latest.isLatest(b), isFalse);
  });

  group('the search sheet', () {
    late List<Map<String, dynamic>> selected;
    late Map<String, Completer<List<dynamic>>> server;

    Future<void> open(WidgetTester t) async {
      selected = [];
      server = {};
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SearchMedicineSheet(
            onSelect: selected.add,
            loadCatalogue: () async => catalogue,
            searchServer: (q) => (server[q] = Completer<List<dynamic>>()).future,
          ),
        ),
      ));
      await t.pumpAndSettle();
    }

    testWidgets('the list shows each price once', (t) async {
      await open(t);
      expect(find.text('₹32.00'), findsOneWidget);
      expect(find.text('₹210.00'), findsOneWidget);
      expect(find.textContaining('₹ ₹'), findsNothing);
    });

    testWidgets('typing filters the loaded list at once', (t) async {
      await open(t);
      await t.enterText(find.byKey(const Key('rx-medicine-search')), 'Amrutha Balli');
      await t.pump();
      expect(find.text('Amrutha Balli Churna'), findsOneWidget);
      expect(find.text('Triphala Churna 100g'), findsNothing);
      // Astra is asked only after typing pauses (300 ms).
      expect(server, isEmpty);
      await t.pump(const Duration(milliseconds: 310));
      expect(server.keys, ['Amrutha Balli']);
      server['Amrutha Balli']!.complete([]);
      await t.pumpAndSettle();
      expect(find.text('Amrutha Balli Churna'), findsOneWidget);
    });

    testWidgets('an older, slower answer never replaces a newer one',
        (t) async {
      await open(t);
      final field = find.byKey(const Key('rx-medicine-search'));
      await t.enterText(field, 'Amru');
      await t.pump(const Duration(milliseconds: 310));
      await t.enterText(field, 'Amrutharishtam');
      await t.pump(const Duration(milliseconds: 310));
      expect(server.keys, ['Amru', 'Amrutharishtam']);

      server['Amrutharishtam']!.complete([
        {'medicine_name': 'Amrutharishtam', 'shopify_variant_id': '200', 'price': '150'}
      ]);
      await t.pump();
      server['Amru']!.complete([
        {'medicine_name': 'Old Answer Tablet', 'shopify_variant_id': '300'}
      ]);
      await t.pumpAndSettle();
      expect(
          find.descendant(
              of: find.byType(ListTile), matching: find.text('Amrutharishtam')),
          findsOneWidget);
      expect(find.text('₹150.00'), findsOneWidget);
      expect(find.text('Old Answer Tablet'), findsNothing);
    });

    testWidgets('the + adds the medicine, as tapping the row does', (t) async {
      await open(t);
      await t.enterText(find.byKey(const Key('rx-medicine-search')), 'trima');
      await t.pump();
      await t.tap(find.byKey(const Key('rx-search-add-0')));
      await t.pump(const Duration(milliseconds: 400));
      server.values.forEach((c) => c.complete([]));
      await t.pumpAndSettle();
      expect(selected, hasLength(1));
      expect(medicineTitle(selected.single), 'Aimil Trima Lip Tablet 60nos');
      expect(find.byTooltip('Add medicine'), findsWidgets);
    });
  });

  group('prescribing not enabled', () {
    test('Astra sign-in role', () {
      expect(prescribingAllowedByRole({'user': {'role': 'doctor'}}), isTrue);
      expect(prescribingAllowedByRole({'data': {'user': {'role': 'Admin'}}}), isTrue);
      expect(prescribingAllowedByRole({'user': {'role': 'patient'}}), isFalse);
      expect(prescribingAllowedByRole({'success': false}), isNull);
      expect(prescribingAllowedByRole(null), isNull);
    });

    test("only refusals of the account itself, not every 403", () {
      expect(isPrescribingRefusal(AstraApiException('Doctor privileges required', 403)), isTrue);
      expect(isPrescribingRefusal(Exception('Doctor privileges required')), isTrue);
      expect(isPrescribingRefusal(AstraApiException('Only doctors can do this.', 403)), isTrue);
      expect(
          isPrescribingRefusal(AstraApiException(
              'Prescribing was turned off for your account in the admin console.', 403)),
          isTrue);
      expect(isPrescribingRefusal(AstraApiException('Forbidden', 403)), isFalse);
      expect(
          isPrescribingRefusal(AstraApiException(
              'You can prescribe only for patients with a visit with you in the last 180 days or coming up.',
              403)),
          isFalse);
      expect(isPrescribingRefusal(AstraApiException('Bad', 400)), isFalse);
    });

    // TestMu run 11: Astra's sign-in role said doctor (no banner), but the
    // send was refused. Only the gate's answer (the send's own checks) may
    // say "allowed"; the sign-in role can only say "no".
    test("up front: the gate's answer, else the role only as a no", () {
      expect(prescribingAllowedByGate({'allowed': true, 'reason': 'ok'}), isTrue);
      expect(prescribingAllowedByGate({'allowed': false, 'reason': 'astra_role'}), isFalse);
      expect(prescribingAllowedByGate({'allowed': null}), isNull);
      expect(prescribingAllowedByGate('x'), isNull);
      expect(prescribingUpFront(gate: {'allowed': true}, gateAnswered: true), isTrue);
      expect(prescribingUpFront(gate: {'allowed': false}, gateAnswered: true), isFalse);
      expect(prescribingUpFront(gate: {'allowed': null}, gateAnswered: true), isNull);
      expect(
          prescribingUpFront(loginRole: {'user': {'role': 'doctor'}}), isNull,
          reason: "the sign-in role isn't what the send checks");
      expect(prescribingUpFront(loginRole: {'user': {'role': 'patient'}}), isFalse);
      expect(prescribingUpFront(), isNull);
    });

    Widget screen(Future<bool?> Function() check) => MaterialApp(
          home: PrescriptionScreen(
            patientId: 'p1',
            patientName: 'Test Patient',
            doctorId: '85',
            astraFillData: const {'extracted_symptoms': ['x']},
            sendLog: MemoryRxSendLog(),
            prescribingCheck: check,
          ),
        );

    testWidgets('said up front when Astra says so', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(screen(() async => false));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('rx-not-enabled-banner')), findsOneWidget);
      expect(find.textContaining("isn't enabled for prescribing"), findsOneWidget);
      expect(await PrescribingRefusals.isRefused('85'), isTrue);
    });

    testWidgets('a refusal remembered from a send shows when unknown',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      await PrescribingRefusals.remember('85', true);
      await t.pumpWidget(screen(() async => null));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('rx-not-enabled-banner')), findsOneWidget);
    });

    testWidgets('no banner once Astra lets the doctor prescribe', (t) async {
      SharedPreferences.setMockInitialValues({});
      await PrescribingRefusals.remember('85', true);
      await t.pumpWidget(screen(() async => true));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('rx-not-enabled-banner')), findsNothing);
      expect(await PrescribingRefusals.isRefused('85'), isFalse);
    });
  });
}
