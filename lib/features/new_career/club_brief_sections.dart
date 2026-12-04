import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../domain/models/game_models.dart';
import '../../domain/season/club_brief.dart';
import '../../domain/season/season_calendar.dart';
import '../../l10n/l10n.dart';

/// Reputasi, keuangan, visi klub, dan misi dewan musim pertama. Dipakai di
/// dialog konfirmasi Karier Baru dan di pesan sambutan dewan (Inbox).
class ClubBriefSections extends StatelessWidget {
  const ClubBriefSections({
    super.key,
    required this.club,
    required this.brief,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 4),
  });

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
        Text(label, style: TextStyle(fontSize: 11, color: Chalk.dim)),
        const SizedBox(height: 2),
        Text(value, style: scoreStyle(size: 22, weight: FontWeight.w600)),
      ],
    ),
  );

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Chalk.dim,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('brief.reputation'),
            style: TextStyle(fontSize: 11, color: Chalk.dim),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${club.reputation}',
                style: scoreStyle(size: 22, weight: FontWeight.w600),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tr('brief.reputationRank', {
                    'rank': brief.reputationRank,
                    'teams': brief.teams,
                  }),
                  style: TextStyle(fontSize: 12, color: Chalk.dim),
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
          _heading(tr('brief.vision')),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: Chalk.white, width: 3)),
            ),
            child: Text(
              tr(brief.visionKey),
              style: const TextStyle(fontSize: 13, height: 1.45),
            ),
          ),
          const SizedBox(height: 14),
          _heading(
            tr('brief.mission', {
              'season': SeasonCalendar.label(SeasonCalendar.firstSeasonYear),
            }),
          ),
          for (var i = 0; i < brief.goals.length; i++) _goal(i),
        ],
      ),
    );
  }

  Widget _goal(int i) {
    final g = brief.goals[i];
    final tag =
        g.main
            ? tr('brief.main')
            : g.key == 'brief.goal.wages'
            ? tr('brief.finance')
            : tr('brief.bonus');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Chalk.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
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
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: g.main ? Chalk.board : Chalk.dim,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(g.key, {'n': g.n ?? 0}),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(tag, style: TextStyle(fontSize: 11, color: Chalk.dim)),
              ],
            ),
          ),
        ],
      ),
    );
  }

}
