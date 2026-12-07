import '../enums/position.dart';

/// Level pemain sungguhan, skala dunia (bukan relatif ke klub), dipakai
/// generator untuk menurunkan atribut.
enum RosterLevel {
  /// Kelas dunia.
  s(16.6),

  /// Pemain inti tim nasional / bintang klub besar.
  a(14.9),

  /// Pemain inti divisi teratas.
  b(13.2),

  /// Pelapis divisi teratas / inti divisi dua.
  c(11.4),

  /// Pelapis divisi dua / inti divisi tiga–empat.
  d(9.6);

  const RosterLevel(this.quality);

  /// Rata-rata atribut (1–20) untuk generator.
  final double quality;

  static RosterLevel parse(String code) =>
      RosterLevel.values.firstWhere((l) => l.name == code.toLowerCase());
}

/// Satu pemain dari roster sungguhan. Nama sudah berupa plesetan
/// (lihat `NameAlias`); aplikasi tidak pernah membawa nama asli.
class RosterEntry {
  const RosterEntry({
    required this.firstName,
    required this.lastName,
    required this.position,
    required this.birthYear,
    required this.nationality,
    required this.level,
  });

  final String firstName;
  final String lastName;
  final Position position;
  final int birthYear;
  final String nationality;
  final RosterLevel level;

  factory RosterEntry.fromJson(Map<String, dynamic> j) => RosterEntry(
    firstName: j['f'] as String,
    lastName: j['l'] as String,
    position: Position.values.byName(j['p'] as String),
    birthYear: j['b'] as int,
    nationality: j['n'] as String,
    level: RosterLevel.parse(j['v'] as String),
  );

  Map<String, dynamic> toJson() => {
    'f': firstName,
    'l': lastName,
    'p': position.name,
    'b': birthYear,
    'n': nationality,
    'v': level.name,
  };

  /// Membaca bagian `rosters` seed: `{clubId: [entry, …]}`.
  static Map<String, List<RosterEntry>> parseAll(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final e in raw.entries)
        e.key as String: [
          for (final p in e.value as List<dynamic>)
            RosterEntry.fromJson(p as Map<String, dynamic>),
        ],
    };
  }
}
