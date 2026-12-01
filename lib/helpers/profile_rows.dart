import 'dart:convert';

/// Doctor profile fields such as `education` and `certificate` are plain
/// strings on the server. The Profile editor stores a JSON-encoded list of
/// maps in them; sign-up stores free text or a file URL. These helpers read
/// either shape without throwing and back the Profile editor, which edits
/// each key as one comma-separated column.

/// Whether [raw] holds a JSON list.
bool isJsonList(String? raw) => _decodeList(raw) != null;

/// Parses [raw] into rows holding a trimmed string for each of [keys].
///
/// A JSON list keeps its map items (other items and blank rows are skipped;
/// non-string values become strings). Any other non-empty value, including
/// malformed JSON, a URL or free text, is one row with the trimmed text
/// under the first key, so nothing is lost. Empty gives `[]`.
List<Map<String, String>> parseJsonRows(String? raw, List<String> keys) {
  final text = (raw ?? '').trim();
  if (text.isEmpty) return [];
  final list = _decodeList(text);
  if (list == null) {
    return [
      {for (final k in keys) k: k == keys.first ? text : ''}
    ];
  }
  final rows = <Map<String, String>>[];
  for (final item in list) {
    if (item is! Map) continue;
    final row = {for (final k in keys) k: _str(item[k])};
    if (row.values.every((v) => v.isEmpty)) continue;
    rows.add(row);
  }
  return rows;
}

/// One comma-separated column per key, as the Profile editor shows them.
/// A comma inside a value would shift every later row, so it becomes " /".
List<String> rowsToColumns(List<Map<String, String>> rows, List<String> keys) {
  return [
    for (final k in keys)
      rows.map((r) => (r[k] ?? '').replaceAll(',', ' /')).join(',')
  ];
}

/// Rows from the editor's comma-separated [columns] (one per key, in order).
/// Columns of different lengths are padded with empty values; blank rows
/// are dropped. Never throws.
List<Map<String, String>> rowsFromColumns(
    List<String> columns, List<String> keys) {
  final split = [
    for (var i = 0; i < keys.length; i++)
      (i < columns.length ? columns[i] : '').split(',')
  ];
  final count = split.fold<int>(0, (n, c) => c.length > n ? c.length : n);
  final rows = <Map<String, String>>[];
  for (var r = 0; r < count; r++) {
    final row = {
      for (var i = 0; i < keys.length; i++)
        keys[i]: r < split[i].length ? split[i][r].trim() : ''
    };
    if (row.values.every((v) => v.isEmpty)) continue;
    rows.add(row);
  }
  return rows;
}

/// The value the Profile editor saves. If the [columns] still equal the
/// [loadedColumns] built from [loadedRaw], [loadedRaw] goes back exactly as
/// loaded (a URL stays a URL); otherwise the rows are sent as a JSON list.
String columnsForSave(List<String> columns, List<String>? loadedColumns,
    String? loadedRaw, List<String> keys) {
  if (loadedRaw != null &&
      loadedColumns != null &&
      _sameColumns(columns, loadedColumns)) {
    return loadedRaw;
  }
  return jsonEncode(rowsFromColumns(columns, keys));
}

bool _sameColumns(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i].trim() != b[i].trim()) return false;
  }
  return true;
}

List<dynamic>? _decodeList(String? raw) {
  final text = (raw ?? '').trim();
  if (!text.startsWith('[')) return null;
  try {
    final decoded = jsonDecode(text);
    return decoded is List ? decoded : null;
  } on FormatException {
    return null;
  }
}

String _str(dynamic v) => v == null ? '' : v.toString().trim();
