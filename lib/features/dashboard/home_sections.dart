import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/club_badge.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../domain/models/game_models.dart';
import '../../domain/models/season_models.dart';
import '../../domain/season/home_briefing.dart';
import '../../domain/season/league_table.dart';
import '../../l10n/l10n.dart';
import '../fixtures/fixtures_screen.dart';
import '../shell/main_shell_screen.dart';
import '../news/news_article.dart';
import '../news/news_article_screen.dart';
import 'dashboard_providers.dart';

String _score(Fixture f) => '${f.homeGoals}–${f.awayGoals}';

String _name(Map<String, Club> clubs, String id) => clubs[id]?.name ?? id;

// --- Perbandingan laga -------------------------------------------------------

/// Adu angka kedua tim di bawah papan laga berikutnya: tim kita selalu di
/// kiri. Nilai yang lebih baik ditulis tebal dengan garis warna klub.
class MatchComparisonPanel extends ConsumerWidget {
  const MatchComparisonPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cmp = ref.watch(matchComparisonProvider).valueOrNull;
    final clubs = ref.watch(allClubsMapProvider).valueOrNull ?? const {};
    if (cmp == null) return const SizedBox.shrink();

    final ours = cmp.ours;
    final theirs = cmp.theirs;
    final accent = Theme.of(context).colorScheme.primary;
    final ourClub = clubs[ours.clubId];
    final theirClub = clubs[theirs.clubId];

    final verdict = switch (cmp.verdict) {
      MatchVerdict.oursFavoured => tr('dash.cmp.favourite', {
        'club': ourClub?.name ?? ours.clubId,
      }),
      MatchVerdict.theirsFavoured => tr('dash.cmp.favourite', {
        'club': theirClub?.name ?? theirs.clubId,
      }),
      MatchVerdict.even => tr('dash.cmp.even'),
    };

    final meeting = cmp.lastMeeting;
    final history =
        meeting == null
            ? tr('dash.cmp.firstMeeting')
            : tr('dash.cmp.lastMeeting', {
              'home': _name(clubs, meeting.homeClubId),
              'score': _score(meeting),
              'away': _name(clubs, meeting.awayClubId),
            });

    final rows = <Widget>[
      if (cmp.started) ...[
        _CompareRow(
          label: tr('dash.cmp.position'),
          left: ours.position,
          right: theirs.position,
          lowerIsBetter: true,
          scale: cmp.teams,
          accent: accent,
        ),
        _CompareRow(
          label: tr('dash.cmp.points'),
          left: ours.points,
          right: theirs.points,
          accent: accent,
        ),
        _CompareRow(
          label: tr('dash.cmp.scored'),
          left: ours.goalsFor,
          right: theirs.goalsFor,
          accent: accent,
        ),
        _CompareRow(
          label: tr('dash.cmp.conceded'),
          left: ours.goalsAgainst,
          right: theirs.goalsAgainst,
          lowerIsBetter: true,
          accent: accent,
        ),
      ],
      _CompareRow(
        label: tr('dash.cmp.strength'),
        left: ours.strength,
        right: theirs.strength,
        accent: accent,
      ),
      if (cmp.started) _FormRow(left: ours.form, right: theirs.form),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 22),
        Row(
          children: [
            Text(
              ourClub?.shortName ?? '',
              style: scoreStyle(size: 15, color: accent),
            ),
            const Spacer(),
            Text(
              theirClub?.shortName ?? '',
              style: scoreStyle(size: 15, color: Chalk.dim),
            ),
          ],
        ),
        ...rows,
        const SizedBox(height: 18),
        Text(
          verdict,
          style: TextStyle(
            fontFamily: Fonts.condensed,
            fontSize: 22,
            height: 1.15,
            fontWeight: FontWeight.w600,
            color: Chalk.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(history, style: TextStyle(fontSize: 13, color: Chalk.dim)),
      ],
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow({
    required this.label,
    required this.left,
    required this.right,
    required this.accent,
    this.lowerIsBetter = false,
    this.scale,
  });

  final String label;
  final int left;
  final int right;
  final Color accent;
  final bool lowerIsBetter;

  /// Untuk posisi: panjang garis = [scale] + 1 − posisi.
  final int? scale;

  @override
  Widget build(BuildContext context) {
    final leftBetter = lowerIsBetter ? left < right : left > right;
    final rightBetter = lowerIsBetter ? right < left : right > left;

    // Tarik tambang: satu tali, simpulnya bergeser ke arah tim yang lebih
    // baik. Bagian tali milik tim kita ditulis dengan warna klub.
    double pull(int v) {
      if (scale != null) return (scale! + 1 - v).toDouble();
      if (lowerIsBetter) return 1 / (v + 1);
      return v.toDouble();
    }

    final a = math.max(pull(left), 0.0);
    final b = math.max(pull(right), 0.0);
    final knot = a + b <= 0 ? 0.5 : (a / (a + b)).clamp(0.12, 0.88);

    Widget value(int v, bool better, TextAlign align) => SizedBox(
      width: 46,
      child: Text(
        '$v',
        textAlign: align,
        style: scoreStyle(
          size: 22,
          weight: better ? FontWeight.w700 : FontWeight.w500,
          color: better ? Chalk.white : Chalk.dim,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          value(left, leftBetter, TextAlign.left),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: Chalk.dim),
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 12,
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final x = c.maxWidth * knot;
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 5,
                            child: Container(height: 2, color: Chalk.line),
                          ),
                          Positioned(
                            left: 0,
                            width: x,
                            top: 4.5,
                            child: Container(
                              height: 3,
                              color: leftBetter ? accent : Chalk.dim,
                            ),
                          ),
                          // Simpul.
                          Positioned(
                            left: x - 1.5,
                            top: 0,
                            child: Container(
                              width: 3,
                              height: 12,
                              color: Chalk.white,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          value(right, rightBetter, TextAlign.right),
        ],
      ),
    );
  }
}

class _FormRow extends StatelessWidget {
  const _FormRow({required this.left, required this.right});

  final List<String> left;
  final List<String> right;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: FormDots(left, size: 15),
              ),
            ),
          ),
          Text(
            tr('dash.cmp.form'),
            style: TextStyle(fontSize: 13, color: Chalk.dim),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                // Urutan terbaru tetap di kanan, sama seperti tim kiri.
                child: FormDots(right, size: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- Posisi klub ---------------------------------------------------------------

/// Potongan klasemen di sekitar klub kita, jarak ke zona terdekat, dan
/// target dewan.
class StandingSection extends ConsumerWidget {
  const StandingSection({super.key, required this.club});

  final Club club;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final table = ref.watch(leagueTableProvider(club.leagueId)).valueOrNull;
    final leagues = ref.watch(leaguesProvider).valueOrNull ?? const [];
    final clubs = ref.watch(allClubsMapProvider).valueOrNull ?? const {};
    if (table == null || table.isEmpty) return const SizedBox.shrink();

    League? league;
    for (final l in leagues) {
      if (l.id == club.leagueId) league = l;
    }
    final tier = league?.tier ?? 1;
    final started = table.any((r) => r.played > 0);
    final w = HomeBriefing.window(table, club.id);
    final gap = HomeBriefing.zoneGap(
      table: table,
      clubId: club.id,
      tier: tier,
      slotPromosi: league?.slotPromosi ?? 2,
      slotDegradasi: league?.slotDegradasi ?? 3,
    );
    final target = LeagueTable.targetPosition(club.reputation, table.length);
    final accent = Theme.of(context).colorScheme.primary;

    void openTable() =>
        ref.read(shellTabProvider.notifier).state = ShellTab.fixtures;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          tr('dash.standing'),
          trailing: TextButton(
            onPressed: openTable,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
            ),
            child: Text(tr('dash.fullTable')),
          ),
        ),
        if (league != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              league.name,
              style: TextStyle(fontSize: 13, color: Chalk.dim),
            ),
          ),
        const _MiniTableHeader(),
        for (var i = w.start; i < w.end; i++)
          _MiniTableRow(
            pos: i + 1,
            row: table[i],
            club: clubs[table[i].clubId],
            ours: table[i].clubId == club.id,
            started: started,
            accent: accent,
            zone:
                started
                    ? leagueZoneColor(
                      i + 1,
                      table.length,
                      tier,
                      slotPromosi: league?.slotPromosi,
                      slotPlayoff: league?.slotPlayoff,
                      slotDegradasi: league?.slotDegradasi,
                    )
                    : null,
          ),
        const SizedBox(height: 10),
        Text(_gapText(gap)),
        const SizedBox(height: 2),
        Text(
          tr('dash.target', {'n': target}),
          style: TextStyle(fontSize: 13, color: Chalk.dim),
        ),
      ],
    );
  }

  static String _gapText(ZoneGap? gap) {
    if (gap == null) return tr('dash.gap.notStarted');
    final n = gap.points;
    if (gap.zone == ZoneKind.safety) {
      return n == 0 ? tr('dash.gap.dropLevel') : tr('dash.gap.drop', {'n': n});
    }
    final zone = switch (gap.zone) {
      ZoneKind.ucl => tr('dash.zone.ucl'),
      ZoneKind.europe => tr('dash.zone.europe'),
      _ => tr('dash.zone.promotion'),
    };
    if (gap.inside) {
      return n == 0
          ? tr('dash.gap.inLevel', {'zone': zone})
          : tr('dash.gap.in', {'zone': zone, 'n': n});
    }
    return n == 0
        ? tr('dash.gap.outLevel', {'zone': zone})
        : tr('dash.gap.out', {'zone': zone, 'n': n});
  }
}

const double _wPos = 24;
const double _wNum = 32;

class _MiniTableHeader extends StatelessWidget {
  const _MiniTableHeader();

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 12, color: Chalk.dim);
    Widget col(String t) => SizedBox(
      width: _wNum,
      child: Text(t, textAlign: TextAlign.right, style: style),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 8, 4),
      child: Row(
        children: [
          const Spacer(),
          col(tr('fixtures.playedShort')),
          col(tr('fixtures.goalDiffShort')),
          col(tr('fixtures.pointsShort')),
        ],
      ),
    );
  }
}

class _MiniTableRow extends StatelessWidget {
  const _MiniTableRow({
    required this.pos,
    required this.row,
    required this.club,
    required this.ours,
    required this.started,
    required this.accent,
    required this.zone,
  });

  final int pos;
  final LeagueTableRow row;
  final Club? club;
  final bool ours;
  final bool started;
  final Color accent;
  final Color? zone;

  @override
  Widget build(BuildContext context) {
    final ink = ours ? Chalk.white : Chalk.white.withValues(alpha: 0.86);
    final gd = row.goalDiff > 0 ? '+${row.goalDiff}' : '${row.goalDiff}';
    Widget num(String t, {bool strong = false}) => SizedBox(
      width: _wNum,
      child: Text(
        t,
        textAlign: TextAlign.right,
        style: scoreStyle(
          size: strong ? 18 : 16,
          weight: strong ? FontWeight.w700 : FontWeight.w500,
          color: strong ? ink : Chalk.dim,
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: ours ? accent.withValues(alpha: 0.14) : null,
        border: Border(bottom: BorderSide(color: Chalk.line)),
      ),
      padding: const EdgeInsets.fromLTRB(0, 7, 8, 7),
      child: Row(
        children: [
          // Tanda zona: coretan kapur pendek di depan nomor posisi.
          SizedBox(
            width: 4,
            height: 18,
            child: ColoredBox(color: zone ?? Colors.transparent),
          ),
          SizedBox(
            width: _wPos + 6,
            child: Text(
              started ? '$pos' : '–',
              textAlign: TextAlign.center,
              style: scoreStyle(size: 17, color: ink),
            ),
          ),
          if (club != null) ClubBadge(club: club!, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              club?.name ?? row.clubId,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: ink,
                fontWeight: ours ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          num('${row.played}'),
          num(gd),
          num('${row.points}', strong: true),
        ],
      ),
    );
  }
}

// --- Berita ------------------------------------------------------------------

/// Kabar liga yang dirangkum dari hasil laga, ditambah kabar bursa terbaru.
/// Setiap baris bisa diketuk untuk membuka halaman beritanya.
class NewsSection extends ConsumerWidget {
  const NewsSection({super.key, required this.club});

  final Club club;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final table = ref.watch(leagueTableProvider(club.leagueId)).valueOrNull;
    final fixtures =
        ref.watch(leagueFixturesProvider(club.leagueId)).valueOrNull;
    final leagues = ref.watch(leaguesProvider).valueOrNull ?? const [];
    final clubs = ref.watch(allClubsMapProvider).valueOrNull ?? const {};
    final transfers = ref.watch(transferNewsProvider).valueOrNull ?? const [];

    final items = <NewsArticle>[];
    String leagueName = '';
    for (final l in leagues) {
      if (l.id == club.leagueId) leagueName = l.name;
    }

    if (table != null && fixtures != null) {
      final round = HomeBriefing.latestRound(fixtures);
      final roundDate =
          round.isEmpty
              ? null
              : round.map((f) => f.date).reduce((a, b) => a.isAfter(b) ? a : b);

      if (table.isNotEmpty && table.first.played > 0) {
        items.add(
          NewsArticle.league(
            text: tr('dash.news.leader', {
              'club': _name(clubs, table.first.clubId),
              'league': leagueName,
              'n': table.first.points,
            }),
            date: roundDate,
            clubIds: [table.first.clubId],
          ),
        );
      }

      final big = HomeBriefing.biggestWin(round);
      if (big != null) {
        final homeWon = big.homeGoals! > big.awayGoals!;
        items.add(
          NewsArticle.league(
            text: tr('dash.news.bigWin', {
              'round': big.round,
              'home': _name(clubs, big.homeClubId),
              'score': _score(big),
              'away': _name(clubs, big.awayClubId),
            }),
            date: big.date,
            // Pemenang lebih dulu: warnanya dipakai di gambar berita.
            clubIds:
                homeWon
                    ? [big.homeClubId, big.awayClubId]
                    : [big.awayClubId, big.homeClubId],
          ),
        );
      }

      if (round.length > 1) {
        final goals = round.fold<int>(
          0,
          (s, f) => s + f.homeGoals! + f.awayGoals!,
        );
        items.add(
          NewsArticle.league(
            text: tr('dash.news.goals', {
              'round': round.first.round,
              'n': goals,
              'm': round.length,
            }),
            date: roundDate,
            clubIds: const [],
          ),
        );
      }

      // Rentetan hasil: klub kita dulu, lalu rentetan menang terpanjang lain.
      final ourRow = table.where((r) => r.clubId == club.id).firstOrNull;
      final ourRun = ourRow == null ? null : HomeBriefing.streak(ourRow.form);
      if (ourRun != null && ourRun.count >= 3 && ourRun.result != 'D') {
        items.add(_streak(club.id, club.name, ourRun, roundDate));
      }
      ({String result, int count})? bestRun;
      String? bestClub;
      for (final r in table) {
        if (r.clubId == club.id) continue;
        final run = HomeBriefing.streak(r.form);
        if (run == null || run.result != 'W' || run.count < 3) continue;
        if (bestRun == null || run.count > bestRun.count) {
          bestRun = run;
          bestClub = r.clubId;
        }
      }
      if (bestRun != null) {
        items.add(
          _streak(bestClub!, _name(clubs, bestClub), bestRun, roundDate),
        );
      }
    }

    for (final t in transfers.take(3)) {
      items.add(NewsArticle.fromTransferNews(t));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(tr('dash.news')),
        if (items.isEmpty)
          Text(
            tr('dash.news.empty'),
            style: newsText(size: 14, color: Chalk.dim),
          )
        else
          for (final a in items) _HeadlineRow(article: a),
      ],
    );
  }

  static NewsArticle _streak(
    String clubId,
    String club,
    ({String result, int count}) run,
    DateTime? date,
  ) => NewsArticle.league(
    text: tr(
      run.result == 'W' ? 'dash.news.winStreak' : 'dash.news.loseStreak',
      {'club': club, 'n': run.count},
    ),
    date: date,
    clubIds: [clubId],
  );
}

/// Satu berita: penanda (tebal, warna jenis) dan tanggal di kiri, judul di
/// kanan. Ketuk untuk membuka halaman berita.
class _HeadlineRow extends StatelessWidget {
  const _HeadlineRow({required this.article});

  final NewsArticle article;

  @override
  Widget build(BuildContext context) {
    final a = article;
    return InkWell(
      onTap: () => openNewsArticle(context, a),
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Chalk.line)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 78,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.tag,
                    style: newsText(
                      size: 13,
                      bold: true,
                      color: newsKindColor(a.kind),
                      height: 1.3,
                    ),
                  ),
                  if (a.date != null)
                    Text(
                      formatDate(a.date!),
                      style: newsText(size: 11, color: Chalk.dim),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Text(
                a.headline,
                style: newsText(size: 14, color: Chalk.white, height: 1.45),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(Icons.chevron_right, size: 18, color: Chalk.dim),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Tiket Eropa ---------------------------------------------------------------

/// Siapa yang sedang memegang tiket Liga Champions, Liga Eropa, dan Liga
/// Konferensi di tiap liga divisi puncak.
class EuropeRaceSection extends ConsumerWidget {
  const EuropeRaceSection({super.key, required this.ourClubId});

  final String? ourClubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final races = ref.watch(europeRaceProvider).valueOrNull;
    final clubs = ref.watch(allClubsMapProvider).valueOrNull ?? const {};
    if (races == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(tr('dash.europe')),
        if (races.isEmpty)
          Text(tr('dash.europe.none'), style: TextStyle(color: Chalk.dim)),
        for (var i = 0; i < races.length; i++) ...[
          if (i > 0) const SizedBox(height: 18),
          _EuropeLeague(race: races[i], clubs: clubs, ourClubId: ourClubId),
        ],
      ],
    );
  }
}

class _EuropeLeague extends StatelessWidget {
  const _EuropeLeague({
    required this.race,
    required this.clubs,
    required this.ourClubId,
  });

  final EuropeRace race;
  final Map<String, Club> clubs;
  final String? ourClubId;

  @override
  Widget build(BuildContext context) {
    final chaser = race.chaser;
    final note =
        race.preseason
            ? tr('dash.europe.preseason')
            : chaser == null
            ? null
            : race.chaserGap == 0
            ? tr('dash.europe.chaserLevel', {'club': _name(clubs, chaser)})
            : tr('dash.europe.chaser', {
              'club': _name(clubs, chaser),
              'n': race.chaserGap,
            });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          race.league.name,
          style: TextStyle(
            fontFamily: Fonts.condensed,
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Chalk.white,
          ),
        ),
        const SizedBox(height: 4),
        _SlotRow(
          label: tr('fixtures.ucl'),
          color: Chalk.blue,
          ids: race.ucl,
          clubs: clubs,
          ourClubId: ourClubId,
        ),
        _SlotRow(
          label: tr('fixtures.uel'),
          color: Chalk.yellow,
          ids: race.uel,
          clubs: clubs,
          ourClubId: ourClubId,
        ),
        _SlotRow(
          label: tr('fixtures.uecl'),
          color: Chalk.green,
          ids: race.uecl,
          clubs: clubs,
          ourClubId: ourClubId,
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(note, style: TextStyle(fontSize: 13, color: Chalk.dim)),
          ),
      ],
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({
    required this.label,
    required this.color,
    required this.ids,
    required this.clubs,
    required this.ourClubId,
  });

  final String label;
  final Color color;
  final List<String> ids;
  final Map<String, Club> clubs;
  final String? ourClubId;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Chalk.line)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Padding(
              padding: const EdgeInsets.only(top: 2, right: 8),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                for (final id in ids)
                  _ClubChip(
                    club: clubs[id],
                    fallback: id,
                    ours: id == ourClubId,
                    accent: accent,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClubChip extends StatelessWidget {
  const _ClubChip({
    required this.club,
    required this.fallback,
    required this.ours,
    required this.accent,
  });

  final Club? club;
  final String fallback;
  final bool ours;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: club?.name ?? fallback,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (club != null) ClubBadge(club: club!, size: 20),
          const SizedBox(width: 4),
          Text(
            club?.shortName ?? fallback,
            style: scoreStyle(
              size: 16,
              weight: ours ? FontWeight.w700 : FontWeight.w500,
              color: ours ? accent : Chalk.white,
            ),
          ),
        ],
      ),
    );
  }
}
