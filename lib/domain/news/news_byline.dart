import '../generators/name_pool.dart';

/// Media dan jurnalis (fiktif) yang menulis satu berita.
class NewsByline {
  const NewsByline({required this.outlet, required this.journalist});

  final String outlet;
  final String journalist;

  /// Inisial jurnalis untuk lencana bulat, mis. "Lucía Ortega" → "LO".
  String get initials {
    final parts = journalist.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    return parts.length == 1 ? first : '$first${parts.last[0]}';
  }
}

/// Byline deterministik: kunci berita yang sama selalu menghasilkan media
/// dan jurnalis yang sama, jadi berita tidak "berganti penulis" tiap dibuka.
///
/// Semua nama media sengaja fiktif agar tidak meniru media sungguhan.
abstract final class NewsBylines {
  static const _outlets = {
    'ESP': ['Crónica del Banquillo', 'Diario La Pizarra', 'Gradas del Sur'],
    'ENG': ['The Touchline Ledger', 'Halfway Line Herald', 'Terrace Weekly'],
    'FRA': [
      'L\'Écho des Tribunes',
      'Carnet du Vestiaire',
      'Le Coin du Poteau',
    ],
  };

  static NewsByline forStory(String key, {String nationId = 'ESP'}) {
    final h = _fnv1a(key);
    final outlets = _outlets[nationId] ?? _outlets['ESP']!;
    final first = NamePool.firstNamesFor(nationId);
    final last = NamePool.lastNamesFor(nationId);
    return NewsByline(
      outlet: outlets[h % outlets.length],
      journalist:
          '${first[(h ~/ 7) % first.length]} '
          '${last[(h ~/ 131) % last.length]}',
    );
  }

  /// FNV-1a 32-bit: stabil antar-platform dan antar-sesi, tidak seperti
  /// [String.hashCode].
  static int _fnv1a(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xffffffff;
    }
    return h;
  }
}
