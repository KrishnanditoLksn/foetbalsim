import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/domain/enums/position.dart';
import 'package:futbol/domain/models/game_models.dart';
import 'package:futbol/domain/models/player_attributes.dart';
import 'package:futbol/domain/models/season_models.dart';
import 'package:futbol/domain/season/home_briefing.dart';

LeagueTableRow row(String id, int pts, {int played = 10, List<String>? form}) =>
    LeagueTableRow(
      clubId: id,
      played: played,
      won: 0,
      drawn: 0,
      lost: 0,
      goalsFor: 0,
      goalsAgainst: 0,
      points: pts,
      form: form ?? const [],
    );

Fixture fx(int id, int round, String h, String a, [int? hg, int? ag]) =>
    Fixture(
      id: id,
      leagueId: 'l1',
      round: round,
      date: DateTime.utc(2026, 9, round),
      homeClubId: h,
      awayClubId: a,
      homeGoals: hg,
      awayGoals: ag,
    );

const league = League(
  id: 'l1',
  nationId: 'ESP',
  name: 'Liga',
  tier: 1,
  jumlahTim: 10,
  slotPromosi: 0,
  slotDegradasi: 3,
  slotPlayoff: 0,
);

void main() {
  // Sepuluh tim: c1 30 poin, turun 2 poin per posisi.
  final table = [for (var i = 1; i <= 10; i++) row('c$i', 32 - i * 2)];

  group('zoneGap', () {
    test('inside the Champions League places, lead over 5th', () {
      final g = HomeBriefing.zoneGap(table: table, clubId: 'c2', tier: 1)!;
      expect(g.zone, ZoneKind.ucl);
      expect(g.inside, isTrue);
      expect(g.points, 28 - 22);
    });

    test('5th chases the Champions League places', () {
      final g = HomeBriefing.zoneGap(table: table, clubId: 'c5', tier: 1)!;
      expect((g.zone, g.inside, g.points), (ZoneKind.ucl, false, 2));
    });

    test('mid-table chases the European places', () {
      final g = HomeBriefing.zoneGap(table: table, clubId: 'c7', tier: 1)!;
      expect((g.zone, g.inside, g.points), (ZoneKind.europe, false, 2));
    });

    test('relegation zone measures distance to safety', () {
      final g = HomeBriefing.zoneGap(table: table, clubId: 'c9', tier: 1)!;
      expect((g.zone, g.inside, g.points), (ZoneKind.safety, false, 4));
    });

    test('lower tier uses promotion places', () {
      final g =
          HomeBriefing.zoneGap(
            table: table,
            clubId: 'c4',
            tier: 2,
            slotPromosi: 2,
            slotDegradasi: 3,
          )!;
      expect((g.zone, g.inside, g.points), (ZoneKind.promotion, false, 4));
    });

    test('null before any match is played', () {
      final fresh = [for (final r in table) row(r.clubId, 0, played: 0)];
      expect(HomeBriefing.zoneGap(table: fresh, clubId: 'c1', tier: 1), isNull);
    });
  });

  test('europeRace splits 4 / 1 / 1 and names the chaser', () {
    final race = HomeBriefing.europeRace(
      league: league,
      table: table,
      clubs: const {},
    );
    expect(race.ucl, ['c1', 'c2', 'c3', 'c4']);
    expect(race.uel, ['c5']);
    expect(race.uecl, ['c6']);
    expect(race.chaser, 'c7');
    expect(race.chaserGap, 2);
    expect(race.preseason, isFalse);
  });

  test('window keeps our club inside five rows, clamped at the edges', () {
    expect(HomeBriefing.window(table, 'c1'), (start: 0, end: 5));
    expect(HomeBriefing.window(table, 'c6'), (start: 3, end: 8));
    expect(HomeBriefing.window(table, 'c10'), (start: 5, end: 10));
  });

  test('latest round, biggest win and streak', () {
    final fixtures = [
      fx(1, 1, 'c1', 'c2', 1, 0),
      fx(2, 2, 'c1', 'c3', 4, 1),
      fx(3, 2, 'c2', 'c4', 2, 2),
      fx(4, 3, 'c1', 'c4'),
    ];
    final round = HomeBriefing.latestRound(fixtures);
    expect(round.map((f) => f.id), [2, 3]);
    expect(HomeBriefing.biggestWin(round)?.id, 2);
    expect(HomeBriefing.biggestWin([fixtures[2]]), isNull);
    expect(HomeBriefing.streak(['L', 'W', 'W', 'W']), (result: 'W', count: 3));
  });

  test('compare finds the earlier meeting and the favourite', () {
    Player p(int ca) => Player(
      id: ca,
      clubId: 'x',
      firstName: 'A',
      lastName: 'B',
      age: 25,
      nationality: 'ESP',
      position: Position.values.first,
      attributes: PlayerAttributes(const {}),
      potentialAbility: ca,
      currentAbility: ca,
      condition: 100,
      morale: 70,
      marketValue: 1,
    );
    final next = fx(9, 20, 'c1', 'c2');
    final cmp = HomeBriefing.compare(
      fixture: next,
      ourClubId: 'c1',
      table: table,
      leagueFixtures: [fx(5, 3, 'c2', 'c1', 0, 2), next],
      ourSquad: [for (var i = 0; i < 11; i++) p(150)],
      theirSquad: [for (var i = 0; i < 11; i++) p(120)],
    );
    expect(cmp.ours.position, 1);
    expect(cmp.theirs.position, 2);
    expect(cmp.lastMeeting?.id, 5);
    expect(cmp.verdict, MatchVerdict.oursFavoured);
  });
}
