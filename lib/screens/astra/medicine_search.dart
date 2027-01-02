/// Medicine search for Smart Prescribe's manual form: matching on the
/// catalogue the sheet already loaded, and one way to read and show a
/// medicine's price.
library;

/// The display name of a catalogue or search item.
String medicineTitle(Map item) =>
    '${item['medicine_name'] ?? item['title'] ?? item['shopify_product_title'] ?? ''}'
        .trim();

/// [text] folded for matching: lower case, words only, doubled letters
/// made single, an "h" after a consonant dropped and "w" read as "v", so
/// the usual spellings of one name meet ("Aaragwadham" / "Aragvadam",
/// "Amrutha" / "Amruta").
String normalizeMedicineText(String text) {
  final words = text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .split(' ')
      .where((w) => w.isNotEmpty);
  return words.map(_foldWord).join(' ');
}

String _foldWord(String w) {
  final out = StringBuffer();
  String? prev;
  for (final ch in w.replaceAll('w', 'v').split('')) {
    if (ch == prev) continue; // "aa" -> "a", "ll" -> "l"
    if (ch == 'h' && prev != null && !'aeiou0123456789'.contains(prev)) {
      continue; // "th" -> "t", "dh" -> "d"
    }
    out.write(ch);
    prev = ch;
  }
  return out.toString();
}

/// Whether [item] matches [query]: every word of the query is found in
/// the name, in any order, case ignored. An empty query matches all.
bool medicineMatches(Map item, String query) {
  final q = normalizeMedicineText(query);
  if (q.isEmpty) return true;
  final name = normalizeMedicineText(medicineTitle(item));
  if (name.isEmpty) return false;
  return q.split(' ').every(name.contains);
}

/// The items of [catalogue] that match [query], names starting with the
/// query first, in catalogue order otherwise.
List<Map> filterMedicines(List catalogue, String query) {
  final matches = catalogue.whereType<Map>().where((m) => medicineMatches(m, query)).toList();
  final q = normalizeMedicineText(query);
  if (q.isEmpty) return matches;
  final starts = <Map>[], rest = <Map>[];
  for (final m in matches) {
    (normalizeMedicineText(medicineTitle(m)).startsWith(q) ? starts : rest).add(m);
  }
  return [...starts, ...rest];
}

/// The variant id of an item, as the prescription sends it.
String medicineVariantId(Map item) {
  final variants = item['variants'];
  final first = variants is List && variants.isNotEmpty && variants.first is Map
      ? variants.first as Map
      : null;
  return '${item['shopify_variant_id'] ?? item['variant_id'] ?? item['id'] ?? first?['id'] ?? ''}'
      .trim();
}

/// The price of an item: its own price, else its first variant's; the same
/// field for the opening list, search results and the added row. Null when
/// there is none (never shown as "₹ 0").
Object? medicinePrice(Map item) {
  bool has(Object? v) => v != null && '$v'.trim().isNotEmpty;
  for (final k in const ['price', 'variant_price', 'shopify_price']) {
    if (has(item[k])) return item[k];
  }
  final variants = item['variants'];
  if (variants is List && variants.isNotEmpty && variants.first is Map) {
    final p = (variants.first as Map)['price'];
    if (has(p)) return p;
  }
  return null;
}

/// [price] shown once with the rupee sign: 32, "32", "32.00", "₹32.00" and
/// "₹ 32" all read "₹32.00". Null (or zero / unreadable) when there is no
/// price to show.
String? formatRupees(Object? price) {
  if (price == null) return null;
  final raw = '$price'
      .replaceAll('₹', '')
      .replaceAll(RegExp(r'\b(INR|Rs\.?)\s*', caseSensitive: false), '')
      .replaceAll(',', '')
      .trim();
  if (raw.isEmpty) return null;
  final n = num.tryParse(raw);
  if (n == null) return '₹$raw';
  if (n <= 0) return null;
  return '₹${n.toStringAsFixed(2)}';
}

/// [server] results after [local] ones, without repeats (same variant id
/// or same name), each given the catalogue's price when it has none.
List<Map> mergeMedicineResults(List<Map> local, List server, List catalogue) {
  final byId = <String, Map>{};
  final byName = <String, Map>{};
  for (final m in catalogue.whereType<Map>()) {
    final id = medicineVariantId(m);
    if (id.isNotEmpty) byId[id] = m;
    byName[normalizeMedicineText(medicineTitle(m))] = m;
  }
  final seen = <String>{};
  String keyOf(Map m) {
    final id = medicineVariantId(m);
    return id.isNotEmpty ? 'id:$id' : 'n:${normalizeMedicineText(medicineTitle(m))}';
  }

  final out = <Map>[];
  for (final m in local) {
    if (seen.add(keyOf(m))) out.add(m);
  }
  for (final m in server.whereType<Map>()) {
    final name = normalizeMedicineText(medicineTitle(m));
    if (out.any((o) => normalizeMedicineText(medicineTitle(o)) == name && name.isNotEmpty)) {
      continue;
    }
    if (!seen.add(keyOf(m))) continue;
    if (medicinePrice(m) == null) {
      final known = byId[medicineVariantId(m)] ?? byName[name];
      final p = known == null ? null : medicinePrice(known);
      out.add(p == null ? m : {...m, 'price': p});
    } else {
      out.add(m);
    }
  }
  return out;
}

/// Hands out a number per request so only the latest one's answer is
/// used: an older, slower answer arriving later is ignored.
class LatestRequest {
  int _seq = 0;

  /// Starts a request; pass the number to [isLatest] when it answers.
  int start() => ++_seq;

  /// Makes every request started so far out of date.
  void cancelAll() => _seq++;

  bool isLatest(int id) => id == _seq;
}
