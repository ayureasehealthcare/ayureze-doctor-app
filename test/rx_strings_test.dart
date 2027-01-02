import 'dart:convert';
import 'dart:io';

import 'package:doctro/constant/rx_strings.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/screens/astra/prescription_delivery.dart';
import 'package:doctro/screens/astra/prescription_screen.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/services/astra_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'support/find_icon.dart';

const langs = ['en', 'hi', 'ta', 'te', 'kn', 'ml', 'mr', 'bn', 'gu', 'pa', 'or'];

Map<String, dynamic> words(String lang) =>
    jsonDecode(File('lib/localization/language/$lang.json')
        .readAsStringSync()
        .replaceFirst('﻿', '')) as Map<String, dynamic>;

/// Pumps [child] in Hindi with the app's own translations.
Future<void> pumpHindi(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // The JSON is loaded from the asset bundle (real async, off the fake clock).
  await tester.runAsync(() async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('hi', 'IN'),
      supportedLocales: const [Locale('en', 'US'), Locale('hi', 'IN')],
      localizationsDelegates: const [
        LanguageLocalization.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    ));
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  await tester.pumpAndSettle();
}

void main() {
  group('keys', () {
    test(
        'every Smart Prescribe key is in all 6 languages, with its placeholders',
        () {
      final en = words('en');
      for (final lang in langs) {
        final w = words(lang);
        for (final entry in RxStrings.en.entries) {
          final v = w[entry.key];
          expect(v, isA<String>(), reason: '$lang: ${entry.key}');
          expect((v as String).trim(), isNotEmpty,
              reason: '$lang: ${entry.key}');
          expect(RxStrings.placeholders(v), RxStrings.placeholders(entry.value),
              reason: '$lang: ${entry.key}');
          if (lang == 'en') {
            expect(v, entry.value,
                reason: 'en.json matches the fallback: ${entry.key}');
          } else {
            expect(v, isNot(entry.value),
                reason: '$lang: ${entry.key} is still English');
          }
        }
        // Every rx_ key in the file, not only the known ones.
        for (final k in w.keys.where((k) => k.startsWith('rx_'))) {
          expect(en[k], isA<String>(), reason: '$lang has $k but en does not');
          expect('${w[k]}'.trim(), isNotEmpty, reason: '$lang: $k');
          expect(RxStrings.placeholders('${w[k]}'),
              RxStrings.placeholders('${en[k]}'),
              reason: '$lang: $k');
        }
      }
    });

    test('the 403 text is the same as the translated key in English', () {
      expect(RxStrings.fallback(RxStrings.errNotEnabled),
          prescribingNotEnabledMessage);
    });

    test('fill replaces each placeholder once', () {
      expect(
          RxStrings.fill('{a} and {b}', {'a': '{b}', 'b': 'x'}), '{b} and x');
      expect(RxStrings.fill('{a} {missing}', {'a': 1}), '1 {missing}');
    });
  });

  group('in Hindi', () {
    final hi = words('hi');
    String t(String key) => '${hi[key] ?? RxStrings.fallback(key)}';

    test(
        'status lines and the summary are translated; Astra\'s own text is not',
        () {
      final d = RxDelivery.fromJson({
        'state': 'ran',
        'pdf': 'queued',
        'result': {
          'errors': ['Shopify cart failed']
        },
        'whatsapp': {'state': 'failed', 'detail': 'Number not on WhatsApp'},
      });
      final lines = rxStatusLines(
              prescriptionId: 'PRES-1',
              result: RxSendResult.sent,
              delivery: d,
              t: t)
          .map((l) => l.text)
          .toList();
      expect(lines.first, 'Astra में प्रिस्क्रिप्शन बनाया गया (PRES-1)');
      expect(lines, contains('Astra ने बताया: Shopify cart failed'));
      expect(
          lines, contains('WhatsApp संदेश विफल रहा: Number not on WhatsApp'));
      expect(rxSendSummary(RxSendResult.sent, d, t: t),
          'प्रिस्क्रिप्शन Astra को भेजा गया। PDF कतार में; WhatsApp विफल (स्थिति में फिर कोशिश करें)।');
    });

    test(
        'missing fields and errors are translated; what goes to Astra stays English',
        () {
      expect(prescriptionMissing({'medicine_name': 'X', 'dosage': '1'}, t: t),
          ['कितनी बार', 'अवधि', 'खाने से पहले/बाद', 'मार्ग', 'अनुपान']);
      expect(
          prescriptionFormMissing(
              diagnosis: '',
              instructions: 'x',
              pathya: '',
              apathya: 'x',
              followUpDate: '',
              noFollowUp: true,
              t: t),
          ['निदान', 'पथ्य (क्या पालन करें)']);
      expect(
          prescriptionSubmitErrorMessage(
              AstraApiException('Doctor privileges required', 403),
              t: t),
          hi[RxStrings.errNotEnabled]);
      expect(
          prescriptionSubmitErrorMessage(
              AstraApiException('Prescription not found', 404),
              t: t),
          'Prescription not found',
          reason: "Astra's own error passes through");
      expect(
          prescriptionSubmitErrorMessage(
              AstraApiException(RxStrings.fallback(RxStrings.errBusy), 409),
              t: t),
          hi[RxStrings.errBusy]);
      expect(
          prescriptionSubmitErrorMessage(
              AstraApiException(
                  "{'message': 'insert or update on table violates foreign key constraint', 'code': '23503'}",
                  500),
              t: t),
          hi[RxStrings.errNotSaved],
          reason: 'a raw database error is never shown');
      expect(
          prescriptionSubmitErrorMessage(
              AstraApiException(RxStrings.fallback(RxStrings.errNotSaved), 502),
              t: t),
          hi[RxStrings.errNotSaved],
          reason: "the gate's plain 502 in the doctor's language");

      final body = buildCreatePrescriptionBody(
        patientId: 'p',
        patientName: 'Asha Rao',
        doctorId: '27',
        diagnosis: 'Sandhigata Vata',
        medicines: [
          {
            'medicine_name': 'Triphala Churna',
            'dosage': '1 tsp',
            'frequency': 'once_daily',
            'timing': 'After Food',
            'duration_days': 30,
            'route': 'Oral',
            'anupana': 'warm water',
          }
        ],
        lifestyleAdvice: prescriptionAdvice(
            instructions: 'Rest', pathya: 'Warm food', apathya: 'Curd'),
      );
      expect((body['medicines'] as List).single['instructions'],
          'Route: Oral. Anupana: warm water.');
      expect((body['medicines'] as List).single['frequency'], 'once_daily');
      expect((body['medicines'] as List).single['timing'], 'After Food');
      expect(body['lifestyle_advice'],
          'Instructions: Rest\nPathya (follow): Warm food\nApathya (avoid): Curd');
      expect(prescriptionReviewLines(body, t: t), [
        'मरीज़: Asha Rao',
        'निदान: Sandhigata Vata',
        '1. Triphala Churna: 1 tsp, दिन में एक बार, खाने के बाद, 30 दिन। Route: Oral. Anupana: warm water.',
        'Instructions: Rest',
        'Pathya (follow): Warm food',
        'Apathya (avoid): Curd',
      ]);
    });

    testWidgets(
        'the prescription screen shows in Hindi; route values stay English',
        (tester) async {
      await pumpHindi(
          tester,
          PrescriptionScreen(
            patientId: 'uid-asha',
            patientName: 'Asha Rao',
            doctorId: '27',
            astraFillData: const {
              'extracted_symptoms': ['knee pain']
            },
            initialMedicines: const [
              {
                'medicine_name': 'Triphala Churna',
                'dosage': '1 tsp',
                'frequency': 'once_daily',
                'timing': 'After Food',
                'duration_days': 30,
                'quantity': 1,
                'instructions': '',
              }
            ],
            sendLog: MemoryRxSendLog(),
          ));
      expect(find.text('Asha Rao के लिए प्रिस्क्रिप्शन'), findsOneWidget);
      expect(find.text('दवाएँ'), findsOneWidget);
      expect(find.text('निदान'), findsOneWidget);
      expect(find.text('1 tsp | दिन में एक बार | 30 दिन'), findsOneWidget);
      expect(find.text('ज़रूरी: मार्ग, अनुपान'), findsOneWidget);
      expect(find.text('दवा जोड़ें'), findsOneWidget);
      expect(find.text('Medicines'), findsNothing);

      await tester.tap(find.byTooltip('खुराक बदलें'));
      await tester.pumpAndSettle();
      expect(find.text('दिन में एक बार'), findsOneWidget,
          reason: 'the frequency label');
      expect(find.text('खाने के बाद'), findsOneWidget,
          reason: 'the food label');
      await tester.tap(find.descendant(
          of: find.byKey(const Key('rx-route')),
          matching: findIcon(AppIcons.expandMore)));
      await tester.pumpAndSettle();
      expect(find.text('नाक से (नस्य)'), findsWidgets);
      await tester.tap(find.text('मुँह से').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('rx-anupana')), 'warm water');
      await tester.tap(find.text('सहेजें'));
      await tester.pumpAndSettle();
      expect(find.text('मार्ग: मुँह से | अनुपान: warm water'), findsOneWidget);
      expect(find.textContaining('ज़रूरी:'), findsNothing);

      await tester.scrollUntilVisible(
          find.text(hi[RxStrings.submit] as String), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(hi[RxStrings.submit] as String));
      await tester.pump();
      expect(
          find.text(
              'निर्देश, पथ्य (क्या पालन करें), अपथ्य (किनसे बचें), फ़ॉलो-अप की तारीख भरें।'),
          findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // Everything filled in and signed: the review shows exactly what goes
      // to Astra, with the English route value.
      await tester.enterText(find.byKey(const Key('rx-instructions')), 'Rest');
      await tester.enterText(find.byKey(const Key('rx-pathya')), 'Warm food');
      await tester.enterText(find.byKey(const Key('rx-apathya')), 'Curd');
      final noFollowUp = find.byKey(const Key('rx-no-follow-up'));
      await tester.scrollUntilVisible(noFollowUp, 200,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(noFollowUp);
      await tester.pumpAndSettle();
      final pad = find.byType(DoctorSignaturePad);
      await tester.scrollUntilVisible(pad, 200,
          scrollable: find.byType(Scrollable).first);
      await tester.runAsync(() async {
        await tester.drag(pad, const Offset(120, 30));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
          find.text(hi[RxStrings.submit] as String), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(hi[RxStrings.submit] as String));
      await tester.pumpAndSettle();
      expect(find.text('देखें और पुष्टि करें'), findsOneWidget);
      expect(
          find.text(
              '1. Triphala Churna: 1 tsp, दिन में एक बार, खाने के बाद, 30 दिन। Route: Oral. Anupana: warm water.'),
          findsOneWidget);
      expect(find.text('Pathya (follow): Warm food'), findsOneWidget);
      expect(find.text('पुष्टि करें और भेजें'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rx-review-cancel')));
      await tester.pumpAndSettle();
    });

    testWidgets('the status sheet shows in Hindi', (tester) async {
      await pumpHindi(
          tester,
          Scaffold(
            body: PrescriptionDeliverySheet(
              prescriptionId: 'PRES-1',
              result: RxSendResult.sent,
              initial: const {
                'state': 'ran',
                'pdf': 'queued',
                'whatsapp': {'state': 'sent'},
              },
              load: (_) async => const {},
              retryWhatsApp: (_) async => const {},
            ),
          ));
      expect(find.text('प्रिस्क्रिप्शन की स्थिति'), findsOneWidget);
      expect(find.text('WhatsApp को भेजा गया, पहुँचने की पुष्टि नहीं'),
          findsOneWidget);
      expect(find.text('फिर जाँचें'), findsOneWidget);
      expect(find.text('Prescription status'), findsNothing);
    });
  });
}
