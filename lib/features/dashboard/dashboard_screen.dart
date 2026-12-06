import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_actions.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../data/services/game_engine.dart';
import '../../domain/models/game_models.dart';
import '../../domain/models/match_models.dart';
import '../../domain/models/season_models.dart';
import '../../domain/season/season_calendar.dart';
import '../../l10n/l10n.dart';
import '../match/match_screen.dart';
import '../news/news_article_screen.dart';
import '../shell/main_shell_screen.dart';
import 'home_sections.dart';

/// Beranda: kepala berwarna klub, angka penting, laga berikutnya, kabar
/// terbaru, dan satu tombol aksi di bawah.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(gameStatusProvider);
    final busy = ref.watch(engineBusyProvider);

    return statusAsync.when(
      skipLoadingOnReload: true,
      loading:
          () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
      error:
          (e, _) => Scaffold(
            body: Center(child: Text(tr('common.error', {'error': '$e'}))),
          ),
      data: (s) {
        final clubId = s.clubId;
        final club =
            clubId == null
                ? null
                : ref.watch(clubByIdProvider(clubId)).valueOrNull;

        return Scaffold(
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              _ClubHeader(club: club, date: s.date),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _NextMatch(status: s, clubId: clubId),
                    const _LatestNews(),
                    const _DayNotes(),
                    if (club != null) StandingSection(club: club),
                    if (club != null) NewsSection(club: club),
                    EuropeRaceSection(ourClubId: clubId),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: _ActionBar(status: s, busy: busy),
        );
      },
    );
  }
}

/// Kepala Beranda dalam warna utama klub. Bagian bawahnya adalah pita tujuh
/// hari (kemarin sampai lima hari ke depan) yang duduk di atas garis warna
/// kedua seperti kerah kaus; hari ini ditandai lidah warna kedua yang naik
/// dari garis itu.
class _ClubHeader extends ConsumerWidget {
  const _ClubHeader({required this.club, required this.date});

  final Club? club;
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Chalk.boardRaised;
    final secondary = Chalk.white;
    final ink = AppTheme.onColor(primary);
    final soft = ink.withValues(alpha: 0.72);
    final top = MediaQuery.paddingOf(context).top;

    // Ikon status bar mengikuti terang/gelapnya warna klub.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          ink.computeLuminance() > 0.5
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
      child: Column(
        children: [
          ColoredBox(
            color: primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20, top + 4, 4, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('dash.season', {
                            'season': SeasonCalendar.label(
                              SeasonCalendar.firstSeasonYear,
                            ),
                          }),
                          style: TextStyle(
                            color: soft,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: tr('dash.toMenu'),
                        color: soft,
                        icon: const Icon(Icons.logout_rounded, size: 22),
                        onPressed:
                            () => Navigator.of(context).pushNamedAndRemoveUntil(
                              AppRoutes.start,
                              (_) => false,
                            ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          club?.name ?? tr('dash.career'),
                          maxLines: 2,
                          style: TextStyle(
                            fontFamily: Fonts.condensed,
                            fontSize: 44,
                            height: 0.95,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                      if (club != null) ...[
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              tr('dash.balance'),
                              style: TextStyle(color: soft, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatMoney(club!.balance),
                              style: scoreStyle(size: 22, color: ink),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _WeekStrip(
                  clubId: club?.id,
                  date: date,
                  ink: ink,
                  accent: secondary,
                ),
              ],
            ),
          ),
          Container(height: 5, color: secondary),
        ],
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Pita kemarin..lima hari lagi. Hari laga memuat kode lawan (kandang
/// ditulis tegak di kotak tinta, tandang hanya garis tepi); laga kemarin
/// memuat skornya.
class _WeekStrip extends ConsumerWidget {
  const _WeekStrip({
    required this.clubId,
    required this.date,
    required this.ink,
    required this.accent,
  });

  final String? clubId;
  final DateTime date;
  final Color ink;
  final Color accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = clubId;
    final fixtures =
        id == null
            ? const <Fixture>[]
            : ref.watch(clubFixturesProvider(id)).valueOrNull ?? const [];
    final clubs = ref.watch(allClubsMapProvider).valueOrNull ?? const {};

    final days = [for (var i = -1; i <= 5; i++) date.add(Duration(days: i))];

    return Semantics(
      label: tr('dash.week'),
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const SizedBox(width: 8),
          for (final d in days)
            Expanded(
              child: _DayCell(
                day: d,
                isToday: _sameDay(d, date),
                isPast: d.isBefore(date) && !_sameDay(d, date),
                fixture: fixtures.where((f) => _sameDay(f.date, d)).firstOrNull,
                clubId: id,
                clubs: clubs,
                ink: ink,
                accent: accent,
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isPast,
    required this.fixture,
    required this.clubId,
    required this.clubs,
    required this.ink,
    required this.accent,
  });

  final DateTime day;
  final bool isToday;
  final bool isPast;
  final Fixture? fixture;
  final String? clubId;
  final Map<String, Club> clubs;
  final Color ink;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final fade = isPast ? 0.45 : (isToday ? 1.0 : 0.78);
    final weekday = tr('weekday.${day.weekday}');
    final abbr = weekday.length > 3 ? weekday.substring(0, 3) : weekday;
    final f = fixture;

    Widget? tag;
    if (f != null) {
      final home = f.homeClubId == clubId;
      final opp = clubs[home ? f.awayClubId : f.homeClubId];
      final code = opp?.shortName ?? '';
      if (f.played) {
        // Skor dari sisi kita lebih dulu.
        final us = home ? f.homeGoals : f.awayGoals;
        final them = home ? f.awayGoals : f.homeGoals;
        tag = Text(
          '$us–$them',
          style: scoreStyle(size: 14, color: ink.withValues(alpha: 0.8)),
        );
      } else {
        tag = Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: home ? ink : null,
            border: Border.all(color: ink, width: 1.4),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Text(
            code,
            style: scoreStyle(
              size: 13,
              color: home ? AppTheme.onColor(ink) : ink,
            ),
          ),
        );
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          abbr,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: ink.withValues(alpha: fade),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '${day.day}',
          style: scoreStyle(
            size: isToday ? 26 : 22,
            weight: isToday ? FontWeight.w700 : FontWeight.w500,
            color: ink.withValues(alpha: fade),
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 22,
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: tag)),
        ),
        const SizedBox(height: 8),
        // Lidah hari ini menyatu dengan garis kerah di bawah kepala.
        Container(
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: isToday ? accent : null,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
          ),
        ),
      ],
    );
  }
}

/// Catatan hari terakhir yang dilewati LANJUTKAN.
class _DayNotes extends ConsumerWidget {
  const _DayNotes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(lastDayReportProvider);
    if (report == null || !report.advanced) return const SizedBox.shrink();
    final notes = report.notes.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(tr('dash.yesterday', {'date': formatDate(report.date)})),
        if (notes.isEmpty)
          Text(tr('dash.quietDay'), style: TextStyle(color: Chalk.dim))
        else
          for (final n in notes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: 9, right: 10),
                    child: SizedBox(
                      width: 8,
                      height: 2,
                      child: ColoredBox(color: Chalk.dim),
                    ),
                  ),
                  Expanded(child: Text(trText(n))),
                ],
              ),
            ),
      ],
    );
  }
}

/// Papan laga berikutnya: dua klub ditulis bersusun seperti di papan
/// pertandingan, tanggal dan jarak hari di kanan.
class _NextMatch extends ConsumerWidget {
  const _NextMatch({required this.status, required this.clubId});

  final GameStatus status;
  final String? clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = status.todayFixture ?? status.nextFixture;
    if (f == null || clubId == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(tr('dash.nextMatch')),
          Text(
            status.seasonOver ? tr('dash.seasonOver') : tr('dash.noFixtures'),
            style: TextStyle(color: Chalk.dim),
          ),
        ],
      );
    }

    final isToday = status.todayFixture != null;
    final days = f.date.difference(status.date).inDays;
    final when =
        isToday
            ? tr('dash.today')
            : days == 1
            ? tr('dash.tomorrow')
            : tr('dash.inDays', {'n': days});

    final hot = isToday ? Chalk.yellow : Chalk.white;

    // Poster laga, bukan kartu: tidak ada kotak, hanya tulisan besar di papan.
    // Hari laga mendapat garis kapur kuning tebal di atasnya.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 18),
        if (isToday) ...[
          Container(height: 3, color: Chalk.yellow),
          const SizedBox(height: 12),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                isToday ? tr('dash.matchToday') : tr('dash.nextMatch'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isToday ? Chalk.yellow : Chalk.dim,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              tr('common.round', {'n': f.round}),
              style: TextStyle(color: Chalk.dim, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const SizedBox(height: 16),
        MatchHero(
          fixture: f,
          clubId: clubId!,
          when: when,
          dateText: formatDateWithDay(f.date),
          hot: hot,
        ),
        const SizedBox(height: 4),
        const MatchComparisonPanel(),
      ],
    );
  }
}

/// Tiga kabar terbaru; yang menunggu keputusan didahulukan.
class _LatestNews extends ConsumerWidget {
  const _LatestNews();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(inboxProvider).valueOrNull;
    if (list == null || list.isEmpty) return const SizedBox.shrink();
    final sorted = [...list]..sort((a, b) {
      final c = (b.needsAction ? 1 : 0).compareTo(a.needsAction ? 1 : 0);
      if (c != 0) return c;
      return b.date.compareTo(a.date);
    });
    void openInbox() =>
        ref.read(shellTabProvider.notifier).state = ShellTab.inbox;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          tr('dash.inbox'),
          trailing: TextButton(
            onPressed: openInbox,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
            ),
            child: Text(tr('dash.openInbox')),
          ),
        ),
        for (final m in sorted.take(3)) ...[
          _NewsRow(message: m, onTap: openInbox),
          const Divider(),
        ],
      ],
    );
  }
}

class _NewsRow extends StatelessWidget {
  const _NewsRow({required this.message, required this.onTap});

  final InboxMessage message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = message;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trText(m.title),
                    style: newsText(
                      size: 14,
                      bold: !m.isRead,
                      color: Chalk.white,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    m.needsAction
                        ? tr('dash.awaitingDecision')
                        : '${m.category.label}, ${formatDate(m.date)}',
                    style: newsText(
                      size: 12,
                      bold: m.needsAction,
                      color: m.needsAction ? Chalk.red : Chalk.dim,
                    ),
                  ),
                ],
              ),
            ),
            if (!m.isRead)
              Padding(
                padding: EdgeInsets.only(top: 6, left: 8),
                child: SizedBox(
                  width: 8,
                  height: 8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Chalk.blue,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Tombol aksi utama, selalu terlihat di bawah layar.
class _ActionBar extends ConsumerWidget {
  const _ActionBar({required this.status, required this.busy});

  final GameStatus status;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = status.pendingActions.length;

    final Widget button;
    if (pending > 0) {
      button = FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Chalk.red,
          foregroundColor: Chalk.boardDeep,
        ),
        onPressed:
            () => ref.read(shellTabProvider.notifier).state = ShellTab.inbox,
        child: Text(tr('dash.decisions', {'n': pending})),
      );
    } else if (status.todayFixture != null) {
      button = FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: Chalk.yellow,
          foregroundColor: Chalk.boardDeep,
        ),
        onPressed: busy ? null : () => _playMatch(context, ref),
        child: Text(tr('dash.playMatch')),
      );
    } else if (status.seasonOver) {
      button = FilledButton(
        onPressed: null,
        child: Text(tr('dash.seasonFinished')),
      );
    } else {
      button = FilledButton(
        onPressed: busy ? null : () => _continue(context, ref),
        child:
            busy
                ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr('dash.continueTo', {
                        'day': tr(
                          'weekday.${status.date.add(const Duration(days: 1)).weekday}',
                        ),
                      }),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.arrow_forward_rounded, size: 20),
                  ],
                ),
      );
    }

    return Container(
      color: Chalk.board,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      child: SizedBox(height: 50, width: double.infinity, child: button),
    );
  }

  /// LANJUTKAN = tepat satu hari. Alasan berhenti ditampilkan bila tanggal
  /// tidak berubah; ringkasan hari muncul di bagian "Kemarin di klub".
  Future<void> _continue(BuildContext context, WidgetRef ref) async {
    final report = await GameActions.advanceDay(ref);
    if (report == null || !context.mounted) return;
    if (report.advanced) return;
    final reason = switch (report.stop) {
      ContinueStop.blockingAction => tr('dash.stopDecision'),
      ContinueStop.matchDay => tr('dash.stopMatch'),
      ContinueStop.seasonOver => tr('dash.seasonOver'),
      ContinueStop.dayLimit || null => '',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(reason)));
  }

  Future<void> _playMatch(BuildContext context, WidgetRef ref) async {
    final res = await Navigator.of(context).push<MatchDayResult>(
      MaterialPageRoute(builder: (_) => const MatchScreen()),
    );
    if (res == null || !context.mounted) return;
    final ours = res.ours;
    await showDialog<void>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(tr('dash.result')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ours.homeName,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '${ours.homeGoals}–${ours.awayGoals}',
                          style: scoreStyle(size: 34),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          ours.awayName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  if (res.recap != null) _MatchRecap(res.recap!),
                  const SizedBox(height: 18),
                  Text(
                    tr('dash.otherMatches'),
                    style: const TextStyle(
                      fontFamily: Fonts.condensed,
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Divider(color: Chalk.dim),
                  if (res.others.isEmpty)
                    Text(
                      tr('dash.noOtherMatches'),
                      style: TextStyle(color: Chalk.dim),
                    ),
                  for (final o in res.others)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              o.homeName,
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          SizedBox(
                            width: 52,
                            child: Text(
                              '${o.homeGoals}–${o.awayGoals}',
                              textAlign: TextAlign.center,
                              style: scoreStyle(size: 18),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              o.awayName,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(tr('dash.backHome')),
              ),
            ],
          ),
    );
  }
}

/// Rekap singkat laga di dialog hasil: pencetak gol, kartu merah, statistik inti.
class _MatchRecap extends StatelessWidget {
  const _MatchRecap(this.r);

  final MatchResultData r;

  @override
  Widget build(BuildContext context) {
    final goals = r.events.where((e) => e.type == MatchEventType.goal).toList();
    final reds = r.events.where((e) => e.type == MatchEventType.red).toList();
    final dim = TextStyle(fontSize: 13, color: Chalk.dim);
    const bold = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);

    Widget stat(String label, int h, int a, {String suffix = ''}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 52, child: Text('$h$suffix', style: bold)),
          Expanded(child: Text(label, textAlign: TextAlign.center, style: dim)),
          SizedBox(
            width: 52,
            child: Text('$a$suffix', textAlign: TextAlign.right, style: bold),
          ),
        ],
      ),
    );

    Widget heading(String t) => Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t,
            style: const TextStyle(
              fontFamily: Fonts.condensed,
              fontSize: 19,
              fontWeight: FontWeight.w600,
            ),
          ),
          Divider(color: Chalk.dim),
        ],
      ),
    );

    Widget eventRow(MatchEvent e) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 44, child: Text(e.label, style: dim)),
          Expanded(
            child: Text(
              e.text,
              style: TextStyle(
                fontSize: 14,
                color: e.type == MatchEventType.red ? Chalk.red : null,
              ),
            ),
          ),
        ],
      ),
    );

    final s = r.stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(tr('dash.recapGoals')),
        if (goals.isEmpty)
          Text(tr('dash.recapNoGoals'), style: dim)
        else
          for (final e in goals) eventRow(e),
        for (final e in reds) eventRow(e),
        heading(tr('dash.recapStats')),
        stat(
          tr('dash.recapPossession'),
          s.homePossession,
          s.awayPossession,
          suffix: '%',
        ),
        stat(tr('dash.recapShots'), s.home.shots, s.away.shots),
        stat(tr('dash.recapOnTarget'), s.home.onTarget, s.away.onTarget),
        stat(tr('dash.recapFouls'), s.home.fouls, s.away.fouls),
        stat(tr('dash.recapYellow'), s.home.yellow, s.away.yellow),
      ],
    );
  }
}
