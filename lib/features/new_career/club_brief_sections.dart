import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../domain/models/game_models.dart';
import '../../domain/season/club_brief.dart';
import '../../domain/season/season_calendar.dart';
import '../../l10n/l10n.dart';

/// Tampilan satu misi yang bisa diubah pemanggil (mis. setelah negosiasi).
typedef GoalView = ({String? title, String? oldTitle, Widget? action});

/// Reputasi, keuangan, visi klub, dan misi dewan musim pertama. Dipakai di
/// dialog konfirmasi Karier Baru dan di pesan sambutan dewan (Inbox).
class ClubBriefSections extends StatelessWidget {
  const ClubBriefSections({
    super.key,
    required this.club,
    required this.brief,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 4),
    this.showClubStats = true,
    this.missionNote,
    this.goalView,
  });

  /// false = hanya visi dan misi (halaman pesan dewan).
  final bool showClubStats;

  /// Teks kecil di kanan judul misi.
  final String? missionNote;

  /// Mengganti judul / menambah tombol pada misi ke-i.
  final GoalView Function(int index, ClubGoal goal)? goalView;

  final Club club;
  final ClubBrief brief;
  final EdgeInsetsGeometry padding;

  /// Angka dengan pemisah ribuan sesuai bahasa.
  static String grouped(int n) {
    final sep = L10n.current == AppLanguage.en ? ',' : '.';
    return n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => sep,
    );
  }

  Widget _stat(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 15, color: Chalk.dim)),
        const SizedBox(height: 2),
        Text(value, style: scoreStyle(size: 26, weight: FontWeight.w600)),
      ],
    ),
  );

  Widget _heading(String text, {String? note}) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 14),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Chalk.dim,
            ),
          ),
        ),
        if (note != null) ...[
          const SizedBox(width: 8),
          Text(note, style: TextStyle(fontSize: 15, color: Chalk.dim)),
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showClubStats) ..._stats(),
          _heading(tr('brief.vision')),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: Chalk.white, width: 3)),
            ),
            child: Text(
              tr(brief.visionKey),
              style: const TextStyle(fontSize: 18, height: 1.45),
            ),
          ),
          const SizedBox(height: 28),
          _heading(
            tr('brief.mission', {
              'season': SeasonCalendar.label(SeasonCalendar.firstSeasonYear),
            }),
            note: missionNote,
          ),
          for (var i = 0; i < brief.goals.length; i++) _goal(i),
        ],
      ),
    );
  }

  List<Widget> _stats() {
    return [
          Text(
            tr('brief.reputation'),
            style: TextStyle(fontSize: 15, color: Chalk.dim),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${club.reputation}',
                style: scoreStyle(size: 26, weight: FontWeight.w600),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tr('brief.reputationRank', {
                    'rank': brief.reputationRank,
                    'teams': brief.teams,
                  }),
                  style: TextStyle(fontSize: 17, color: Chalk.dim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(
              value: club.reputation / 100,
              minHeight: 6,
              color: Chalk.white,
              backgroundColor: Chalk.line,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _stat(tr('brief.balance'), formatMoney(club.balance)),
              _stat(tr('brief.transfer'), formatMoney(club.transferBudget)),
              _stat(tr('brief.wage'), formatMoney(club.wageBudget)),
            ],
          ),
          const SizedBox(height: 16),
    ];
  }

  Widget _goal(int i) {
    final g = brief.goals[i];
    final view = goalView?.call(i, g);
    final tag =
        g.main
            ? tr('brief.main')
            : g.key == 'brief.goal.wages'
            ? tr('brief.finance')
            : tr('brief.bonus');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Chalk.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: g.main ? Chalk.white : null,
              border: Border.all(
                color: g.main ? Chalk.white : Chalk.dim,
                width: 1.5,
              ),
            ),
            child: Text(
              '${i + 1}',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: g.main ? Chalk.board : Chalk.dim,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  view?.title ?? tr(g.key, {'n': g.n ?? 0}),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (view?.oldTitle != null) const SizedBox(height: 4),
                if (view?.oldTitle != null)
                  Text(
                    view!.oldTitle!,
                    style: TextStyle(
                      fontSize: 15,
                      color: Chalk.dim,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(tag, style: TextStyle(fontSize: 15, color: Chalk.dim)),
                    if (view?.action != null) view!.action!,
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

}
