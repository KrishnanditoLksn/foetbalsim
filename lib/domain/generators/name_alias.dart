/// Plesetan nama pemain sungguhan: satu perubahan kecil per kata sehingga
/// nama masih dikenali tetapi tidak sama persis.
///
/// - Nama depan: aturan konsonan lebih dulu (Marcus → Markus), kalau tidak
///   ada yang cocok, vokal ditukar.
/// - Nama belakang: hanya kata terpanjang yang diubah, lewat vokal suku kata
///   akhir (Rashford → Rashfard); partikel seperti "de", "van", "ter" tetap.
///
/// Hasilnya deterministik: nama yang sama selalu menjadi plesetan yang sama.
/// Dipakai oleh `tool/build_rosters.dart`; aplikasi hanya membawa hasilnya.
abstract final class NameAlias {
  static const _particles = {
    'al',
    'ben',
    'bin',
    'da',
    'das',
    'de',
    'del',
    'della',
    'den',
    'der',
    'des',
    'di',
    'do',
    'dos',
    'du',
    'el',
    'la',
    'le',
    'los',
    'mac',
    'st',
    'ten',
    'ter',
    'van',
    'von',
    'y',
  };

  /// Aturan konsonan, dicoba berurutan; yang pertama cocok dipakai sekali.
  static final List<(RegExp, String)> _consonantRules = [
    (RegExp('ph'), 'f'),
    (RegExp('th'), 't'),
    (RegExp('ck'), 'k'),
    (RegExp('c(?=[aouáóú])'), 'k'),
    (RegExp('qu'), 'k'),
    (RegExp('w'), 'v'),
    (RegExp('z'), 's'),
    (RegExp('v'), 'b'),
    (RegExp('k(?=[aouáóú])'), 'c'),
    (RegExp('rr'), 'r'),
    (RegExp('ll'), 'l'),
    (RegExp('ss'), 's'),
    (RegExp('tt'), 't'),
    (RegExp('nn'), 'n'),
    (RegExp('mm'), 'm'),
    (RegExp('ff'), 'f'),
    (RegExp('(?<=.)y'), 'i'),
  ];

  /// Tukar vokal (aksen dipertahankan bentuknya).
  static const _vowelSwap = {
    'a': 'e',
    'á': 'é',
    'à': 'è',
    'â': 'ê',
    'ã': 'õ',
    'ä': 'ë',
    'e': 'a',
    'é': 'á',
    'è': 'à',
    'ê': 'â',
    'ë': 'ä',
    'i': 'e',
    'í': 'é',
    'ì': 'è',
    'î': 'ê',
    'ï': 'ë',
    'o': 'a',
    'ó': 'á',
    'ò': 'à',
    'ô': 'â',
    'õ': 'ã',
    'ö': 'ä',
    'u': 'o',
    'ú': 'ó',
    'ù': 'ò',
    'û': 'ô',
    'ü': 'ö',
  };

  /// Memecah nama lengkap menjadi (depan, belakang) yang sudah diplesetkan.
  /// Kata pertama = nama depan; nama satu kata (Pedri) → depan kosong.
  static (String, String) split(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return ('', aliasSurname(parts.first));
    return (aliasGiven(parts.first), aliasSurname(parts.skip(1).join(' ')));
  }

  /// Nama lengkap plesetan, mis. "Marcus Rashford" → "Markus Rashfard".
  static String full(String fullName) {
    final (first, last) = split(fullName);
    return first.isEmpty ? last : '$first $last';
  }

  static String aliasGiven(String name) {
    final changed = _consonant(name) ?? _vowel(name);
    return changed ?? '${name}o';
  }

  static String aliasSurname(String name) {
    final words = name.split(' ');
    var idx = -1;
    var best = 0;
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (_particles.contains(w.toLowerCase())) continue;
      if (w.length > best) {
        best = w.length;
        idx = i;
      }
    }
    if (idx < 0) idx = words.length - 1;
    final w = words[idx];
    words[idx] = _vowel(w) ?? _consonant(w) ?? '${w}o';
    return words.join(' ');
  }

  static String? _consonant(String word) {
    final lower = word.toLowerCase();
    for (final (re, rep) in _consonantRules) {
      final m = re.firstMatch(lower);
      if (m == null) continue;
      final original = word.substring(m.start, m.end);
      final upper =
          original.isNotEmpty && original[0] != original[0].toLowerCase();
      final replacement = upper ? rep[0].toUpperCase() + rep.substring(1) : rep;
      return word.replaceRange(m.start, m.end, replacement);
    }
    return null;
  }

  /// Vokal terakhir yang bukan huruf terakhir (Lamine → Lamene, bukan
  /// Lamina); kalau tidak ada, vokal terakhir.
  static String? _vowel(String word) {
    int? pick;
    int? lastAny;
    for (var i = 0; i < word.length; i++) {
      if (_vowelSwap.containsKey(word[i].toLowerCase())) {
        lastAny = i;
        if (i < word.length - 1) pick = i;
      }
    }
    final at = pick ?? lastAny;
    if (at == null) return null;
    final c = word[at];
    final swapped = _vowelSwap[c.toLowerCase()]!;
    final out = c == c.toLowerCase() ? swapped : swapped.toUpperCase();
    return word.replaceRange(at, at + 1, out);
  }
}
