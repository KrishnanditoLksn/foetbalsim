import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/widgets/club_badge.dart';
import '../../domain/models/game_models.dart';
import '../../domain/season/club_brief.dart';
import '../../l10n/l10n.dart';
import 'club_brief_sections.dart';

/// Dialog konfirmasi saat klub dipilih di Karier Baru: detail klub, visi, dan
/// misi dewan musim pertama. Mengembalikan `true` bila pemain menekan Mulai.
class ClubConfirmDialog extends StatelessWidget {
  const ClubConfirmDialog({
    super.key,
    required this.club,
    required this.league,
    required this.brief,
    required this.managerName,
  });

  final Club club;
  final League league;
  final ClubBrief brief;
  final String managerName;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Chalk.line),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [_hero(), ClubBriefSections(club: club, brief: brief), _confirmText()],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: TextButton.styleFrom(foregroundColor: Chalk.dim),
                    child: Text(tr('common.cancel')),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(tr('newCareer.start')),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      decoration: BoxDecoration(
        color: Chalk.boardRaised,
        border: Border(bottom: BorderSide(color: Chalk.line)),
      ),
      child: Row(
        children: [
          ClubBadge(club: club, size: 66),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  club.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: Fonts.condensed,
                    fontSize: 34,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: Chalk.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${club.stadiumName} · '
                  '${tr('brief.seats', {'n': ClubBriefSections.grouped(club.capacity)})}',
                  style: TextStyle(fontSize: 12, color: Chalk.dim),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Chalk.board,
                    border: Border.all(color: Chalk.line),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '${league.name} · Tier ${league.tier}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _confirmText() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Text(
        tr('newCareer.confirm', {'name': managerName, 'club': club.name}),
        style: TextStyle(fontSize: 13, color: Chalk.dim),
      ),
    );
  }
}
