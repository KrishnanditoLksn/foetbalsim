import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/core/widgets/nation_flag.dart';
import 'package:futbol/data/repositories/world_repository.dart';
import 'package:futbol/domain/generators/world_generator.dart';
import 'package:futbol/domain/models/game_models.dart';
import 'package:futbol/domain/season/fixture_generator.dart';
import 'package:futbol/domain/season/season_calendar.dart';

void main() {
  final spainJson = File('assets/seed/spain.json').readAsStringSync();
  final englandJson = File('assets/seed/england.json').readAsStringSync();
  final franceJson = File('assets/seed/france.json').readAsStringSync();
  final mergedJson = WorldRepository.mergeSeedJsons([
    spainJson,
    englandJson,
    franceJson,
  ]);

  group('Multi-league world seed (Spain + England EFL + France)', () {
    late WorldBlueprint world;
    setUpAll(() {
      world = WorldGenerator.generate(seedJson: mergedJson, seed: 2026);
    });

    test('3 negara, 7 liga, 150 klub unik', () {
      expect(world.nations.map((n) => n.id).toSet(), {'ESP', 'ENG', 'FRA'});
      expect(world.leagues.length, 7);
      expect(world.clubs.length, 150);
      expect(world.clubs.map((c) => c.id).toSet().length, 150);

      int countOf(String leagueId) =>
          world.clubs.where((c) => c.leagueId == leagueId).length;
      expect(countOf('laliga'), 20);
      expect(countOf('laliga-hypermotion'), 22);
      expect(countOf('efl-championship'), 24);
      expect(countOf('efl-league-one'), 24);
      expect(countOf('efl-league-two'), 24);
      expect(countOf('ligue-1'), 18);
      expect(countOf('ligue-2'), 18);
    });

    test('validasi metadata semua klub dan liga', () {
      final hex = RegExp(r'^#[0-9A-Fa-f]{6}$');
      for (final league in world.leagues) {
        final count = world.clubs.where((c) => c.leagueId == league.id).length;
        expect(count, league.jumlahTim, reason: league.name);
      }
      for (final c in world.clubs) {
        expect(c.shortName.length, 3, reason: '${c.name} (${c.shortName})');
        expect(hex.hasMatch(c.primaryColor), isTrue, reason: c.name);
        expect(hex.hasMatch(c.secondaryColor), isTrue, reason: c.name);
        expect(c.reputation, inInclusiveRange(1, 100), reason: c.name);
      }
    });

    test(
      'mayoritas kebangsaan pemain sesuai negara liga dan bendera didukung',
      () {
        double domesticShare(String leagueId, String nationId) {
          final clubIds =
              world.clubs
                  .where((c) => c.leagueId == leagueId)
                  .map((c) => c.id)
                  .toSet();
          final ps =
              world.players.where((p) => clubIds.contains(p.clubId)).toList();
          final dom = ps.where((p) => p.nationality == nationId).length;
          return dom / ps.length;
        }

        expect(domesticShare('efl-championship', 'ENG'), greaterThan(0.55));
        expect(domesticShare('ligue-1', 'FRA'), greaterThan(0.55));
        expect(domesticShare('laliga', 'ESP'), greaterThan(0.55));

        for (final p in world.players) {
          expect(
            NationFlag.supportedCodes.contains(p.nationality),
            isTrue,
            reason: 'Unsupported flag code: ${p.nationality}',
          );
        }
      },
    );

    test('rata-rata CA bertingkat sesuai divisi di Inggris dan Prancis', () {
      double avgCa(String leagueId) {
        final clubIds =
            world.clubs
                .where((c) => c.leagueId == leagueId)
                .map((c) => c.id)
                .toSet();
        final ps = world.players.where((p) => clubIds.contains(p.clubId));
        return ps.fold<int>(0, (s, p) => s + p.currentAbility) / ps.length;
      }

      expect(avgCa('efl-championship'), greaterThan(avgCa('efl-league-one')));
      expect(avgCa('efl-league-one'), greaterThan(avgCa('efl-league-two')));
      expect(avgCa('ligue-1'), greaterThan(avgCa('ligue-2')));
    });

    // test('jadwal musim valid untuk seluruh 7 liga termasuk EFL 24 tim (46 pekan)', () {
    //   for (final league in world.leagues) {
    //     final ids =
    //         world.clubs
    //             .where((c) => c.leagueId == league.id)
    //             .map((c) => c.id)
    //             .toList()
    //           ..sort();
    //     final last =
    //         league.tier == 1
    //             ? SeasonCalendar.lastLeagueRound(SeasonCalendar.firstSeasonYear)
    //             : SeasonCalendar.lastSecondTierRound(
    //               SeasonCalendar.firstSeasonYear,
    //             );
    //     final rounds = 2 * (ids.length - 1);
    //     final dates = SeasonCalendar.roundDates(
    //       startYear: SeasonCalendar.firstSeasonYear,
    //       rounds: rounds,
    //       last: last,
    //     );
    //     expect(dates.length, rounds, reason: league.name);
    //     final fixtures = FixtureGenerator.generate(
    //       leagueId: league.id,
    //       clubIds: ids,
    //       roundSaturdays: dates,
    //     );
    //     expect(
    //       fixtures.length,
    //       ids.length * (ids.length - 1),
    //       reason: league.name,
    //     );
    //   }
    // });
  });
}
