import 'dart:math' as math;

import '../models/game_models.dart';
import '../models/season_models.dart';

/// Tiket Eropa dari divisi puncak: 1–4 Liga Champions, 5 Liga Eropa,
/// 6 Liga Konferensi.
enum EuropeSlot { ucl, uel, uecl }

abstract final class EuropePlaces {
  static const ucl = 4;
  static const uel = 5;
  static const uecl = 6;

  static EuropeSlot? forPosition(int pos) {
    if (pos <= ucl) return EuropeSlot.ucl;
    if (pos <= uel) return EuropeSlot.uel;
    if (pos <= uecl) return EuropeSlot.uecl;
    return null;
  }
}

/// Angka satu tim untuk perbandingan laga.
class TeamSnapshot {
  const TeamSnapshot({
    required this.clubId,
    required this.position,
    required this.points,
    required this.played,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.form,
    required this.strength,
  });

  final String clubId;
  final int position; // 1-based
  final int points;
  final int played;
  final int goalsFor;
  final int goalsAgainst;
  final List<String> form;

  /// Rata-rata CA sebelas pemain terbaik.
  final int strength;
}

enum MatchVerdict { oursFavoured, theirsFavoured, even }

class MatchComparison {
  const MatchComparison({
    required this.fixture,
    required this.ours,
    required this.theirs,
    required this.teams,
    required this.oursAtHome,
    required this.lastMeeting,
    required this.verdict,
  });

  final Fixture fixture;
  final TeamSnapshot ours;
  final TeamSnapshot theirs;
  final int teams;
  final bool oursAtHome;

  /// Laga yang sudah dimainkan antara kedua tim musim ini (terbaru).
  final Fixture? lastMeeting;
  final MatchVerdict verdict;

  bool get started => ours.played > 0 || theirs.played > 0;
}

/// Jarak poin klub ke batas zona terdekat yang berarti.
enum ZoneKind { ucl, europe, promotion, safety }

class ZoneGap {
  const ZoneGap({
    required this.zone,
    required this.inside,
    required this.points,
  });

  final ZoneKind zone;

  /// true: sudah di dalam zona ([points] = keunggulan atas tim di luar).
  /// false: di luar zona ([points] = kekurangan poin).
  final bool inside;
  final int points;
}

/// Perebutan tiket Eropa di satu liga divisi puncak.
class EuropeRace {
  const EuropeRace({
    required this.league,
    required this.ucl,
    required this.uel,
    required this.uecl,
    required this.chaser,
    required this.chaserGap,
    required this.preseason,
  });

  final League league;
  final List<String> ucl;
  final List<String> uel;
  final List<String> uecl;

  /// Tim pertama di luar zona Eropa dan jarak poinnya ke posisi 6.
  final String? chaser;
  final int chaserGap;

  /// Belum ada laga: urutan memakai reputasi klub.
  final bool preseason;
}

abstract final class HomeBriefing {
  /// Selisih kekuatan (plus keuntungan kandang) yang dianggap jelas.
  static const verdictMargin = 6;
  static const homeAdvantage = 3;

  /// Rata-rata CA sebelas pemain terbaik (0 bila skuad kosong).
  static int squadStrength(List<Player> squad) {
    if (squad.isEmpty) return 0;
    final cas =
        squad.map((p) => p.currentAbility).toList()
          ..sort((a, b) => b.compareTo(a));
    final best = cas.take(11).toList();
    return (best.reduce((a, b) => a + b) / best.length).round();
  }

  static TeamSnapshot snapshot(
    String clubId,
    List<LeagueTableRow> table,
    List<Player> squad,
  ) {
    final idx = table.indexWhere((r) => r.clubId == clubId);
    final row = idx < 0 ? null : table[idx];
    return TeamSnapshot(
      clubId: clubId,
      position: idx < 0 ? table.length : idx + 1,
      points: row?.points ?? 0,
      played: row?.played ?? 0,
      goalsFor: row?.goalsFor ?? 0,
      goalsAgainst: row?.goalsAgainst ?? 0,
      form: row?.form ?? const [],
      strength: squadStrength(squad),
    );
  }

  static MatchComparison compare({
    required Fixture fixture,
    required String ourClubId,
    required List<LeagueTableRow> table,
    required List<Fixture> leagueFixtures,
    required List<Player> ourSquad,
    required List<Player> theirSquad,
  }) {
    final atHome = fixture.homeClubId == ourClubId;
    final theirId = atHome ? fixture.awayClubId : fixture.homeClubId;
    final ours = snapshot(ourClubId, table, ourSquad);
    final theirs = snapshot(theirId, table, theirSquad);

    final meetings =
        leagueFixtures
            .where(
              (f) => f.played && f.involves(ourClubId) && f.involves(theirId),
            )
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));

    final edge =
        ours.strength -
        theirs.strength +
        (atHome ? homeAdvantage : -homeAdvantage);
    final verdict =
        edge >= verdictMargin
            ? MatchVerdict.oursFavoured
            : edge <= -verdictMargin
            ? MatchVerdict.theirsFavoured
            : MatchVerdict.even;

    return MatchComparison(
      fixture: fixture,
      ours: ours,
      theirs: theirs,
      teams: table.length,
      oursAtHome: atHome,
      lastMeeting: meetings.isEmpty ? null : meetings.first,
      verdict: verdict,
    );
  }

  /// Zona terdekat yang relevan untuk posisi [pos] (1-based). Null bila
  /// belum ada laga atau klub tidak di klasemen.
  static ZoneGap? zoneGap({
    required List<LeagueTableRow> table,
    required String clubId,
    required int tier,
    int slotPromosi = 2,
    int slotDegradasi = 3,
  }) {
    final idx = table.indexWhere((r) => r.clubId == clubId);
    if (idx < 0 || table[idx].played == 0) return null;
    final pos = idx + 1;
    final pts = table[idx].points;
    final teams = table.length;
    int ptsAt(int position) => table[position - 1].points;

    final safeLine = teams - slotDegradasi;
    if (slotDegradasi > 0 && pos > safeLine) {
      return ZoneGap(
        zone: ZoneKind.safety,
        inside: false,
        points: ptsAt(safeLine) - pts,
      );
    }

    if (tier == 1) {
      final uclLine = math.min(EuropePlaces.ucl, teams - 1);
      final europeLine = math.min(EuropePlaces.uecl, teams - 1);
      if (pos <= uclLine) {
        return ZoneGap(
          zone: ZoneKind.ucl,
          inside: true,
          points: pts - ptsAt(uclLine + 1),
        );
      }
      if (pos <= europeLine) {
        return ZoneGap(
          zone: ZoneKind.ucl,
          inside: false,
          points: ptsAt(uclLine) - pts,
        );
      }
      return ZoneGap(
        zone: ZoneKind.europe,
        inside: false,
        points: ptsAt(europeLine) - pts,
      );
    }

    final up = math.min(math.max(slotPromosi, 1), teams - 1);
    if (pos <= up) {
      return ZoneGap(
        zone: ZoneKind.promotion,
        inside: true,
        points: pts - ptsAt(up + 1),
      );
    }
    return ZoneGap(
      zone: ZoneKind.promotion,
      inside: false,
      points: ptsAt(up) - pts,
    );
  }

  /// Lima baris klasemen di sekitar [clubId] (lebih sedikit bila liga kecil).
  static ({int start, int end}) window(
    List<LeagueTableRow> table,
    String clubId, {
    int size = 5,
  }) {
    final idx = math.max(0, table.indexWhere((r) => r.clubId == clubId));
    final n = math.min(size, table.length);
    final start = (idx - n ~/ 2).clamp(0, table.length - n);
    return (start: start, end: start + n);
  }

  static EuropeRace europeRace({
    required League league,
    required List<LeagueTableRow> table,
    required Map<String, Club> clubs,
  }) {
    final preseason = table.every((r) => r.played == 0);
    final order =
        preseason
            ? ([...table]..sort((a, b) {
              final ra = clubs[a.clubId]?.reputation ?? 0;
              final rb = clubs[b.clubId]?.reputation ?? 0;
              final c = rb.compareTo(ra);
              return c != 0 ? c : a.clubId.compareTo(b.clubId);
            }))
            : table;
    final ids = order.map((r) => r.clubId).toList();

    List<String> slice(int from, int to) =>
        ids.sublist(math.min(from, ids.length), math.min(to, ids.length));

    final hasChaser = !preseason && order.length > EuropePlaces.uecl;
    return EuropeRace(
      league: league,
      ucl: slice(0, EuropePlaces.ucl),
      uel: slice(EuropePlaces.ucl, EuropePlaces.uel),
      uecl: slice(EuropePlaces.uel, EuropePlaces.uecl),
      chaser: hasChaser ? ids[EuropePlaces.uecl] : null,
      chaserGap:
          hasChaser
              ? order[EuropePlaces.uecl - 1].points -
                  order[EuropePlaces.uecl].points
              : 0,
      preseason: preseason,
    );
  }

  /// Laga pekan terakhir yang sudah selesai dimainkan seluruhnya atau
  /// sebagian (pekan dengan nomor terbesar yang punya hasil).
  static List<Fixture> latestRound(List<Fixture> fixtures) {
    final played = fixtures.where((f) => f.played);
    if (played.isEmpty) return const [];
    final round = played.map((f) => f.round).reduce(math.max);
    return played.where((f) => f.round == round).toList();
  }

  /// Kemenangan dengan selisih gol terbesar (null bila semuanya seri).
  static Fixture? biggestWin(List<Fixture> round) {
    Fixture? best;
    var margin = 0;
    for (final f in round) {
      final m = (f.homeGoals! - f.awayGoals!).abs();
      if (m > margin ||
          (m == margin &&
              best != null &&
              f.homeGoals! + f.awayGoals! >
                  best.homeGoals! + best.awayGoals!)) {
        margin = m;
        best = m == 0 ? null : f;
      }
    }
    return best;
  }

  /// Hasil beruntun di ujung [form]: ('W', 3) = tiga kemenangan terakhir.
  static ({String result, int count})? streak(List<String> form) {
    if (form.isEmpty) return null;
    final last = form.last;
    var n = 0;
    for (var i = form.length - 1; i >= 0 && form[i] == last; i--) {
      n++;
    }
    return (result: last, count: n);
  }
}
