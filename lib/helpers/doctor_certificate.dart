import 'package:doctro/helpers/profile_rows.dart';

/// The doctor profile `certificate` field: the Profile editor stores a JSON
/// list of `{"certificate", "certificate_year"}`; Clinical Profile sign-up
/// stores the uploaded certificate's URL, or an empty string.

/// Keys of one certificate entry, in the Profile editor's column order.
const certificateKeys = ['certificate', 'certificate_year'];

/// Parses [raw] into certificate entries. A single URL or other text
/// (including malformed JSON) is one entry holding that text; empty
/// gives `[]`. Never throws.
List<Map<String, String>> parseCertificates(String? raw) =>
    parseJsonRows(raw, certificateKeys);
