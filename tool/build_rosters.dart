// Membangun roster pemain sungguhan dengan nama plesetan.
//
//   dart run tool/build_rosters.dart          # tulis assets/seed/rosters/*.json
//   dart run tool/build_rosters.dart --check  # gagal bila aset belum diperbarui
//
// Sumber (nama ASLI) ada di tool/rosters/<negara>.txt dan tidak ikut dibundel
// ke aplikasi; yang dibundel hanya hasil plesetannya.
import 'dart:io';

import 'roster_source.dart';

void main(List<String> args) {
  final check = args.contains('--check');
  var stale = false;
  var total = 0;
  for (final nation in rosterNations) {
    final srcPath = 'tool/rosters/$nation.txt';
    final outPath = 'assets/seed/rosters/$nation.json';
    final known = clubIdsOfSeed(
      File('assets/seed/$nation.json').readAsStringSync(),
    );
    final rosters = parseRosterSource(
      File(srcPath).readAsStringSync(),
      file: srcPath,
      knownClubs: known,
    );
    final players = rosters.values.fold<int>(0, (s, l) => s + l.length);
    total += players;
    final encoded = encodeRosterAsset(rosters);
    final out = File(outPath);
    if (check) {
      if (!out.existsSync() ||
          out.readAsStringSync().replaceAll('\r\n', '\n') != encoded) {
        stderr.writeln('$outPath belum diperbarui');
        stale = true;
      }
    } else {
      out.parent.createSync(recursive: true);
      out.writeAsStringSync(encoded);
    }
    stdout.writeln(
      '$nation: ${rosters.length}/${known.length} klub, $players pemain',
    );
  }
  stdout.writeln('total: $total pemain');
  if (stale) {
    stderr.writeln('Jalankan: dart run tool/build_rosters.dart');
    exitCode = 1;
  }
}
