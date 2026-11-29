import 'dart:convert';

import 'package:doctro/helpers/profile_rows.dart';

/// The doctor profile `education` field is a plain string on the server.
/// The Profile editor stores a JSON-encoded list of
/// `{"degree", "college", "year"}` maps in it; older sign-ups stored free
/// text such as "BAMS, MD". These helpers read either shape, show it as
/// readable text and write it back in the shape it came in.

/// Keys of one education entry, in the Profile editor's column order.
const educationKeys = ['degree', 'college', 'year'];

/// Whether [raw] holds the JSON list shape (as written by the Profile editor).
bool isEducationJsonList(String? raw) => isJsonList(raw);

/// Parses [raw] into entries with string `degree`, `college` and `year`.
///
/// A JSON list keeps its entries (non-map items and blank entries are
/// skipped; non-string values become strings). Any other non-empty value,
/// including malformed JSON, is kept as one entry whose `degree` is the
/// trimmed text, so nothing the doctor typed is lost. Empty gives `[]`.
List<Map<String, String>> parseEducation(String? raw) =>
    parseJsonRows(raw, educationKeys);

/// Readable text for [raw], e.g. "BAMS, Govt Ayurveda College (2010)";
/// several entries are joined with "; ".
String formatEducation(String? raw) =>
    parseEducation(raw).map(_formatEntry).join('; ');

/// Parses text in the [formatEducation] form back into entries: entries are
/// split on ";" or new lines, a trailing "(2010)" or "2010" is the year,
/// the part before the first comma is the degree and the rest the college.
List<Map<String, String>> parseEducationText(String text) {
  final entries = <Map<String, String>>[];
  for (var part in text.split(RegExp(r'[;\n]'))) {
    part = part.trim();
    if (part.isEmpty) continue;
    var year = '';
    final yearMatch =
        RegExp(r'[\s,]*\(?\s*((?:19|20)\d{2})\s*\)?$').firstMatch(part);
    if (yearMatch != null) {
      year = yearMatch.group(1)!;
      part = part.substring(0, yearMatch.start).trim();
    }
    final comma = part.indexOf(',');
    final degree = (comma < 0 ? part : part.substring(0, comma)).trim();
    final college = comma < 0 ? '' : part.substring(comma + 1).trim();
    if (degree.isEmpty && college.isEmpty && year.isEmpty) continue;
    entries.add({'degree': degree, 'college': college, 'year': year});
  }
  return entries;
}

/// The value to send back for the edited [text], given the [originalRaw]
/// value loaded from the server.
///
/// Unchanged text sends [originalRaw] untouched. If the server held the
/// JSON list shape, the edited text is parsed back into that list so the
/// Profile editor keeps working; otherwise the trimmed text is sent as is.
String educationForSave(String text, String? originalRaw) {
  final original = originalRaw ?? '';
  if (text.trim() == formatEducation(original).trim()) return original;
  if (isEducationJsonList(original)) {
    return jsonEncode(parseEducationText(text));
  }
  return text.trim();
}

String _formatEntry(Map<String, String> e) {
  final head =
      [e['degree']!, e['college']!].where((s) => s.isNotEmpty).join(', ');
  final year = e['year']!;
  if (year.isEmpty) return head;
  return head.isEmpty ? year : '$head ($year)';
}
