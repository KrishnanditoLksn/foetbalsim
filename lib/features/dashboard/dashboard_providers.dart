import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/season/home_briefing.dart';

/// Perbandingan tim kita dengan lawan di laga berikutnya.
final matchComparisonProvider = FutureProvider<MatchComparison?>((ref) async {
  final status = await ref.watch(gameStatusProvider.future);
  final clubId = status.clubId;
  final f = status.todayFixture ?? status.nextFixture;
  if (clubId == null || f == null) return null;

  final theirId = f.homeClubId == clubId ? f.awayClubId : f.homeClubId;
  final (table, fixtures, ourSquad, theirSquad) =
      await (
        ref.watch(leagueTableProvider(f.leagueId).future),
        ref.watch(leagueFixturesProvider(f.leagueId).future),
        ref.watch(squadProvider(clubId).future),
        ref.watch(squadProvider(theirId).future),
      ).wait;
  return HomeBriefing.compare(
    fixture: f,
    ourClubId: clubId,
    table: table,
    leagueFixtures: fixtures,
    ourSquad: ourSquad,
    theirSquad: theirSquad,
  );
});

/// Perebutan tiket Liga Champions, Liga Eropa, dan Liga Konferensi di
/// setiap liga divisi puncak dalam save ini.
final europeRaceProvider = FutureProvider<List<EuropeRace>>((ref) async {
  final leagues = await ref.watch(leaguesProvider.future);
  final clubs = await ref.watch(allClubsMapProvider.future);
  final top = leagues.where((l) => l.tier == 1).toList();
  final tables = await Future.wait([
    for (final l in top) ref.watch(leagueTableProvider(l.id).future),
  ]);
  return [
    for (var i = 0; i < top.length; i++)
      HomeBriefing.europeRace(league: top[i], table: tables[i], clubs: clubs),
  ];
});
