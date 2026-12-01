import 'dart:convert';

import 'package:doctro/helpers/doctor_certificate.dart';
import 'package:doctro/helpers/doctor_education.dart';
import 'package:doctro/helpers/profile_rows.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads [raw] into the Profile editor's columns, as profile.dart does.
List<String> eduColumns(String? raw) =>
    rowsToColumns(parseEducation(raw), educationKeys);
List<String> certColumns(String? raw) =>
    rowsToColumns(parseCertificates(raw), certificateKeys);

void main() {
  // Shapes seen in the live doctor_profile / update_doctor log.
  const liveEducationPlain = 'TEST ACCOUNT - not a real doctor';
  const liveEducationJson =
      '[{"degree": "TEST", "college": "TEST", "year": "2010"}]';
  const liveCertificateJson =
      '[{"certificate": "TEST", "certificate_year": "2010"}]';
  const liveCertificateFrcs =
      '[{"certificate":"FRCS","certificate_year":"2003"}]';
  const certificateUrl =
      'https://ayureze.org/public/images/upload/certificate_27.png';

  group('parseCertificates', () {
    test('JSON lists from the live log', () {
      expect(parseCertificates(liveCertificateJson), [
        {'certificate': 'TEST', 'certificate_year': '2010'}
      ]);
      expect(parseCertificates(liveCertificateFrcs), [
        {'certificate': 'FRCS', 'certificate_year': '2003'}
      ]);
    });

    test('a single URL (Clinical Profile sign-up) is one entry', () {
      expect(parseCertificates(certificateUrl), [
        {'certificate': certificateUrl, 'certificate_year': ''}
      ]);
    });

    test('empty, null and malformed never throw', () {
      expect(parseCertificates(null), isEmpty);
      expect(parseCertificates(''), isEmpty);
      expect(parseCertificates('[]'), isEmpty);
      expect(parseCertificates('[{"certificate":"FR'), [
        {'certificate': '[{"certificate":"FR', 'certificate_year': ''}
      ]);
      expect(parseCertificates('[1, null, {"certificate_year": 2003}]'), [
        {'certificate': '', 'certificate_year': '2003'}
      ]);
    });
  });

  group('rowsFromColumns', () {
    test('legacy "BAMS, MD" with empty college/year pads, never throws', () {
      expect(rowsFromColumns(['BAMS, MD', '', ''], educationKeys), [
        {'degree': 'BAMS', 'college': '', 'year': ''},
        {'degree': 'MD', 'college': '', 'year': ''},
      ]);
    });

    test('pads whichever column is short', () {
      expect(
          rowsFromColumns(['BAMS', 'A,B', '2010,2012,2014'], educationKeys), [
        {'degree': 'BAMS', 'college': 'A', 'year': '2010'},
        {'degree': '', 'college': 'B', 'year': '2012'},
        {'degree': '', 'college': '', 'year': '2014'},
      ]);
      expect(rowsFromColumns(['FRCS,MRCP', ''], certificateKeys), [
        {'certificate': 'FRCS', 'certificate_year': ''},
        {'certificate': 'MRCP', 'certificate_year': ''},
      ]);
    });

    test('missing columns, empty columns and blank rows', () {
      expect(rowsFromColumns(['BAMS'], educationKeys), [
        {'degree': 'BAMS', 'college': '', 'year': ''}
      ]);
      expect(rowsFromColumns([], educationKeys), isEmpty);
      expect(rowsFromColumns(['', '', ''], educationKeys), isEmpty);
      expect(rowsFromColumns(['BAMS,,MD', ',,', ''], educationKeys).length, 2);
    });
  });

  group('Profile editor columns', () {
    test('JSON list loads into aligned columns and back', () {
      const two =
          '[{"degree":"BAMS","college":"Govt Ayurveda College","year":"2010"},'
          '{"degree":"MD","college":"NIA Jaipur","year":"2014"}]';
      final cols = eduColumns(two);
      expect(
          cols, ['BAMS,MD', 'Govt Ayurveda College,NIA Jaipur', '2010,2014']);
      expect(rowsFromColumns(cols, educationKeys), parseEducation(two));
    });

    test('a comma inside a value does not shift later rows', () {
      const raw = '[{"degree":"BAMS","college":"Govt College, Kerala",'
          '"year":"2010"},{"degree":"MD","college":"NIA","year":"2014"}]';
      final rows = rowsFromColumns(eduColumns(raw), educationKeys);
      expect(rows[0]['college'], 'Govt College / Kerala');
      expect(rows[1], {'degree': 'MD', 'college': 'NIA', 'year': '2014'});
    });

    test('legacy plain education loads into the degree column', () {
      expect(eduColumns(liveEducationPlain), [liveEducationPlain, '', '']);
      expect(eduColumns('BAMS, MD'), ['BAMS / MD', '', '']);
      expect(eduColumns(null), ['', '', '']);
    });

    test('a certificate URL loads into the certificate column', () {
      expect(certColumns(certificateUrl), [certificateUrl, '']);
      expect(certColumns(''), ['', '']);
    });
  });

  group('columnsForSave', () {
    test('unchanged values go back exactly as loaded', () {
      for (final raw in [
        liveEducationPlain,
        liveEducationJson,
        'BAMS, MD',
        '[{"degree":"BAMS","college":"Govt Ay',
        '',
      ]) {
        expect(
            columnsForSave(
                eduColumns(raw), eduColumns(raw), raw, educationKeys),
            raw);
      }
      for (final raw in [
        certificateUrl,
        liveCertificateJson,
        liveCertificateFrcs,
        '',
      ]) {
        expect(
            columnsForSave(
                certColumns(raw), certColumns(raw), raw, certificateKeys),
            raw);
      }
    });

    test('edited values are saved as the JSON list, nothing lost', () {
      final cols = certColumns(certificateUrl);
      final edited = ['${cols[0]},FRCS', '${cols[1]},2003'];
      expect(
          jsonDecode(
              columnsForSave(edited, cols, certificateUrl, certificateKeys)),
          [
            {'certificate': certificateUrl, 'certificate_year': ''},
            {'certificate': 'FRCS', 'certificate_year': '2003'},
          ]);

      final legacy = eduColumns('BAMS, MD');
      expect(
          jsonDecode(columnsForSave(
              ['BAMS / MD', 'NIA', '2014'], legacy, 'BAMS, MD', educationKeys)),
          [
            {'degree': 'BAMS / MD', 'college': 'NIA', 'year': '2014'}
          ]);
    });

    test('nothing loaded (null) saves a JSON list', () {
      expect(columnsForSave(['', '', ''], null, null, educationKeys), '[]');
      expect(
          columnsForSave(
              ['BAMS', '', '2010'], eduColumns(null), null, educationKeys),
          '[{"degree":"BAMS","college":"","year":"2010"}]');
    });

    test('whitespace-only edits count as unchanged', () {
      expect(
          columnsForSave([' BAMS ', 'NIA', '2014'], ['BAMS', 'NIA', '2014'],
              'raw', educationKeys),
          'raw');
    });
  });

  test('Clinical Profile and Profile editor read the same entries', () {
    for (final raw in [liveEducationPlain, liveEducationJson, '', null]) {
      expect(
          rowsFromColumns(eduColumns(raw), educationKeys), parseEducation(raw));
    }
    expect(formatEducation(liveEducationJson), 'TEST, TEST (2010)');
  });
}
