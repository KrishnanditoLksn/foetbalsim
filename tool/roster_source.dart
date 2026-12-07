import 'dart:convert';

import 'package:futbol/domain/enums/position.dart';
import 'package:futbol/domain/generators/name_alias.dart';
import 'package:futbol/domain/generators/real_roster.dart';

/// Negara yang punya file sumber `tool/rosters/<nama>.txt`.
const rosterNations = ['spain', 'england', 'france'];

/// Batas pemain sungguhan per klub (= ukuran skuad generator).
const maxPerClub = 25;

/// Kesalahan format di file sumber, lengkap dengan nomor baris.
class RosterFormatError implements Exception {
  RosterFormatError(this.file, this.line, this.message);

  final String file;
  final int line;
  final String message;

  @override
  String toString() => '$file:$line: $message';
}

/// Membaca file sumber roster (nama ASLI) menjadi entri dengan nama
/// plesetan.
///
/// Format per baris:
/// ```
/// @club-id
/// POS|Nama Lengkap|tahun lahir|KODE NEGARA|level
/// ```
/// POS memakai label posisi game (GK, DR, DC, DL, DMC, MC, MR, ML, AMC, AMR,
/// AML, ST); level S/A/B/C/D (lihat [RosterLevel]). Baris kosong dan baris
/// diawali `#` dilewati.
Map<String, List<RosterEntry>> parseRosterSource(
  String text, {
  required String file,
  required Set<String> knownClubs,
}) {
  final byLabel = {for (final p in Position.values) p.label: p};
  final out = <String, List<RosterEntry>>{};
  String? club;
  final lines = const LineSplitter().convert(text);
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    final n = i + 1;
    if (line.isEmpty || line.startsWith('#')) continue;
    if (line.startsWith('@')) {
      club = line.substring(1).trim();
      if (!knownClubs.contains(club)) {
        throw RosterFormatError(file, n, 'klub tidak ada di seed: $club');
      }
      if (out.containsKey(club)) {
        throw RosterFormatError(file, n, 'klub ditulis dua kali: $club');
      }
      out[club] = [];
      continue;
    }
    if (club == null) {
      throw RosterFormatError(file, n, 'pemain sebelum baris @club-id');
    }
    final f = line.split('|').map((s) => s.trim()).toList();
    if (f.length != 5) {
      throw RosterFormatError(file, n, 'harus 5 kolom dipisah |');
    }
    final pos = byLabel[f[0].toUpperCase()];
    if (pos == null) throw RosterFormatError(file, n, 'posisi: ${f[0]}');
    final year = int.tryParse(f[2]);
    if (year == null || year < 1975 || year > 2012) {
      throw RosterFormatError(file, n, 'tahun lahir: ${f[2]}');
    }
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(f[3])) {
      throw RosterFormatError(file, n, 'kode negara 3 huruf: ${f[3]}');
    }
    final RosterLevel level;
    try {
      level = RosterLevel.parse(f[4]);
    } on StateError {
      throw RosterFormatError(file, n, 'level S/A/B/C/D: ${f[4]}');
    }
    final (first, last) = NameAlias.split(f[1]);
    out[club]!.add(
      RosterEntry(
        firstName: first,
        lastName: last,
        position: pos,
        birthYear: year,
        nationality: f[3],
        level: level,
      ),
    );
    if (out[club]!.length > maxPerClub) {
      throw RosterFormatError(file, n, '$club lebih dari $maxPerClub pemain');
    }
  }
  return out;
}

/// Isi file aset `assets/seed/rosters/<negara>.json`: satu pemain per baris
/// agar diff mudah dibaca.
String encodeRosterAsset(Map<String, List<RosterEntry>> rosters) {
  final b =
      StringBuffer()
        ..writeln('{')
        ..writeln(
          '  "note": "Dibuat oleh tool/build_rosters.dart. Jangan diedit '
          'manual; nama sudah berupa plesetan.",',
        )
        ..writeln('  "rosters": {');
  final clubs = rosters.keys.toList();
  for (var c = 0; c < clubs.length; c++) {
    final list = rosters[clubs[c]]!;
    b.writeln('    ${jsonEncode(clubs[c])}: [');
    for (var i = 0; i < list.length; i++) {
      final comma = i == list.length - 1 ? '' : ',';
      b.writeln('      ${jsonEncode(list[i].toJson())}$comma');
    }
    b.writeln('    ]${c == clubs.length - 1 ? '' : ','}');
  }
  b
    ..writeln('  }')
    ..writeln('}');
  return b.toString();
}

/// Id klub di seed negara (untuk validasi).
Set<String> clubIdsOfSeed(String seedJson) {
  final root = jsonDecode(seedJson) as Map<String, dynamic>;
  return {
    for (final c in root['clubs'] as List<dynamic>) (c as Map)['id'] as String,
  };
}
