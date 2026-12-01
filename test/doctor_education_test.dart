import 'dart:convert';

import 'package:doctro/helpers/doctor_education.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const serverJson =
      '[{"degree":"BAMS","college":"Govt Ayurveda College","year":"2010"},'
      '{"degree":"MD","college":"NIA Jaipur","year":"2014"}]';

  group('parseEducation', () {
    test('reads the JSON list stored by the Profile editor', () {
      expect(parseEducation(serverJson), [
        {'degree': 'BAMS', 'college': 'Govt Ayurveda College', 'year': '2010'},
        {'degree': 'MD', 'college': 'NIA Jaipur', 'year': '2014'},
      ]);
    });

    test('empty and null give no entries', () {
      expect(parseEducation(null), isEmpty);
      expect(parseEducation(''), isEmpty);
      expect(parseEducation('   '), isEmpty);
      expect(parseEducation('[]'), isEmpty);
    });

    test('a plain legacy string is one entry, kept whole', () {
      expect(parseEducation(' BAMS, MD '), [
        {'degree': 'BAMS, MD', 'college': '', 'year': ''}
      ]);
    });

    test('malformed JSON is kept as text, not thrown', () {
      const bad = '[{"degree":"BAMS","college":"Govt Ay';
      expect(parseEducation(bad), [
        {'degree': bad, 'college': '', 'year': ''}
      ]);
    });

    test('odd items: numbers, nulls, non-maps and blank entries', () {
      expect(
          parseEducation('[{"degree":"BAMS","college":null,"year":2010},"x",{},'
              '{"degree":" ","college":"","year":""}]'),
          [
            {'degree': 'BAMS', 'college': '', 'year': '2010'}
          ]);
    });

    test('a JSON object (not a list) is treated as text', () {
      expect(parseEducation('{"degree":"BAMS"}').single['degree'],
          '{"degree":"BAMS"}');
    });
  });

  group('formatEducation', () {
    test('shows readable text instead of raw JSON', () {
      expect(formatEducation(serverJson),
          'BAMS, Govt Ayurveda College (2010); MD, NIA Jaipur (2014)');
    });

    test('omits missing parts', () {
      expect(formatEducation('[{"degree":"BAMS","college":"","year":""}]'),
          'BAMS');
      expect(
          formatEducation('[{"degree":"BAMS","year":"2010"}]'), 'BAMS (2010)');
      expect(formatEducation('[{"year":"2010"}]'), '2010');
    });

    test('legacy, empty and malformed values', () {
      expect(formatEducation('BAMS, MD'), 'BAMS, MD');
      expect(formatEducation(null), '');
      expect(formatEducation('[oops'), '[oops');
    });
  });

  group('parseEducationText', () {
    test('round-trips the formatted text', () {
      expect(parseEducationText(formatEducation(serverJson)),
          parseEducation(serverJson));
    });

    test('splits on new lines, accepts a bare year and blank parts', () {
      expect(parseEducationText('BAMS, Govt College, Kerala 2010\n\n ; MD'), [
        {'degree': 'BAMS', 'college': 'Govt College, Kerala', 'year': '2010'},
        {'degree': 'MD', 'college': '', 'year': ''},
      ]);
    });

    test('empty text gives no entries', () {
      expect(parseEducationText('  ;\n '), isEmpty);
    });
  });

  group('educationForSave', () {
    test('unchanged text sends the server value back untouched', () {
      expect(educationForSave(formatEducation(serverJson), serverJson),
          serverJson);
      expect(educationForSave('BAMS, MD', 'BAMS, MD'), 'BAMS, MD');
      expect(educationForSave('', null), '');
    });

    test('an edited JSON-list value is sent back as a JSON list', () {
      final sent =
          educationForSave('BAMS, Govt Ayurveda College (2011)', serverJson);
      expect(jsonDecode(sent), [
        {'degree': 'BAMS', 'college': 'Govt Ayurveda College', 'year': '2011'}
      ]);
    });

    test('a cleared JSON-list value is sent as an empty list', () {
      expect(educationForSave('', serverJson), '[]');
    });

    test('plain or new values stay plain text, as before', () {
      expect(educationForSave(' BAMS, MD ', null), 'BAMS, MD');
      expect(educationForSave('BAMS', 'BUMS'), 'BAMS');
    });
  });
}
