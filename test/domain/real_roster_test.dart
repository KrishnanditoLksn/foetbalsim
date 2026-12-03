import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/data/repositories/world_repository.dart';
import 'package:futbol/domain/enums/position.dart';
import 'package:futbol/domain/generators/name_alias.dart';
import 'package:futbol/domain/generators/world_generator.dart';
import 'package:futbol/domain/season/season_calendar.dart';

import '../../tool/roster_source.dart';

void main() {
  String seedWith(Map<String, dynamic> rosters) {
    final root =
        jsonDecode(File('assets/seed/spain.json').readAsStringSync())
            as Map<String, dynamic>;
    root['rosters'] = rosters;
    return jsonEncode(root);
  }

  test('pemain roster masuk skuad, sisa slot diisi generator', () {
    final world = WorldGenerator.generate(
      seedJson: seedWith({
        'barcelona': [
          {
            'f': 'Markus',
            'l': 'Rashfard',
            'p': 'aml',
            'b': 1997,
            'n': 'ENG',
            'v': 's',
          },
          {'f': '', 'l': 'Padri', 'p': 'mc', 'b': 2002, 'n': 'ESP', 'v': 's'},
          {
            'f': 'Joen',
            'l': 'Cadangan',
            'p': 'gk',
            'b': 2006,
            'n': 'ESP',
            'v': 'd',
          },
        ],
      }),
      seed: 3,
    );
    final squad = world.players.where((p) => p.clubId == 'barcelona').toList();
    expect(squad, hasLength(WorldGenerator.squadTemplate.length));

    final rash = squad.firstWhere((p) => p.lastName == 'Rashfard');
    expect(rash.fullName, 'Markus Rashfard');
    expect(rash.position, Position.aml);
    expect(rash.nationality, 'ENG');
    expect(rash.age, SeasonCalendar.firstSeasonYear - 1997);

    // Pemain satu nama: tanpa spasi di depan.
    expect(squad.firstWhere((p) => p.lastName == 'Padri').fullName, 'Padri');

    // Level S jauh di atas level D.
    final backup = squad.firstWhere((p) => p.lastName == 'Cadangan');
    expect(rash.currentAbility, greaterThan(backup.currentAbility + 30));

    // Komposisi tetap: 3 kiper (1 roster + 2 generator).
    expect(
      squad.where((p) => p.position.group == PositionGroup.goalkeeper),
      hasLength(3),
    );
  });

  test('aset roster sinkron dengan sumber dan tanpa nama asli', () {
    for (final nation in rosterNations) {
      final src = File('tool/rosters/$nation.txt').readAsStringSync();
      final parsed = parseRosterSource(
        src,
        file: nation,
        knownClubs: clubIdsOfSeed(
          File('assets/seed/$nation.json').readAsStringSync(),
        ),
      );
      final asset = File(
        'assets/seed/rosters/$nation.json',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      expect(
        asset,
        encodeRosterAsset(parsed),
        reason: 'Jalankan: dart run tool/build_rosters.dart',
      );

      // Tidak ada nama asli (sumber) yang lolos ke aset.
      final names = jsonDecode(asset)['rosters'] as Map<String, dynamic>;
      final shipped = {
        for (final list in names.values)
          for (final p in list as List<dynamic>)
            ((p as Map)['f'] as String).isEmpty
                ? p['l'] as String
                : '${p['f']} ${p['l']}',
      };
      for (final line in src.split('\n')) {
        if (line.trim().startsWith('#')) continue;
        final f = line.trim().split('|');
        if (f.length != 5) continue;
        expect(shipped.contains(f[1].trim()), isFalse, reason: f[1]);
        expect(shipped, contains(NameAlias.full(f[1].trim())));
      }
    }
  });

  test('dunia penuh dengan semua roster: setiap klub 25 pemain', () {
    final parts = [
      for (final p in [
        ...WorldRepository.worldSeedAssets,
        ...WorldRepository.rosterAssets,
      ])
        File(p).readAsStringSync(),
    ];
    final world = WorldGenerator.generate(
      seedJson: WorldRepository.mergeSeedJsons(parts),
      seed: 7,
    );
    final byClub = <String, int>{};
    for (final p in world.players) {
      byClub[p.clubId] = (byClub[p.clubId] ?? 0) + 1;
    }
    expect(byClub.length, world.clubs.length);
    expect(byClub.values.toSet(), {WorldGenerator.squadTemplate.length});
    expect(world.players.any((p) => p.fullName == 'Markus Rashfard'), isFalse);
    expect(world.players.any((p) => p.lastName == 'Yamel'), isTrue);
  });
}
