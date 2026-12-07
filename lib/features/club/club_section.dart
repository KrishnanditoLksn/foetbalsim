import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/club_badge.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../domain/models/game_models.dart';
import '../../domain/season/club_brief.dart';
import '../../l10n/l10n.dart';
import 'finance_screen.dart';

String groupThousands(int n) => n.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => L10n.current == AppLanguage.en ? ',' : '.',
);

void openFinance(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const FinanceScreen()));
}

/// Bagian Klub di Beranda: profil, status, ringkasan skuad, dan kondisi
/// keuangan. Ketuk bagian keuangan untuk membuka halaman Keuangan.
class ClubSection extends ConsumerWidget {
  const ClubSection({super.key, required this.club});

  final Club club;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final table = ref.watch(leagueTableProvider(club.leagueId)).valueOrNull;
    final leagues = ref.watch(leaguesProvider).valueOrNull ?? const [];
    final leagueClubs =
        ref.watch(leagueClubsProvider(club.leagueId)).valueOrNull ?? const [];
    final squad = ref.watch(squadProvider(club.id)).valueOrNull ?? const [];
    final contracts =
        ref.watch(clubContractsProvider(club.id)).valueOrNull ?? const {};

    League? league;
    for (final l in leagues) {
      if (l.id == club.leagueId) league = l;
    }

    final started = table?.any((r) => r.played > 0) ?? false;
    final posIndex = table?.indexWhere((r) => r.clubId == club.id) ?? -1;
    final position = started && posIndex >= 0 ? '${posIndex + 1}' : '–';

    ClubBrief? brief;
    if (league != null && leagueClubs.isNotEmpty) {
      brief = ClubBrief.of(club, league, leagueClubs);
    }

    final avgAge =
        squad.isEmpty
            ? 0.0
            : squad.fold<int>(0, (s, p) => s + p.age) / squad.length;
    final avgRating =
        squad.isEmpty
            ? 0
            : (squad.fold<int>(0, (s, p) => s + p.currentAbility) /
                    squad.length)
                .round();
    final squadValue = squad.fold<int>(0, (s, p) => s + p.marketValue);
    final wageBill = contracts.values.fold<int>(0, (s, c) => s + c.wage);
    final wageUse =
        club.wageBudget <= 0 ? 0.0 : (wageBill / club.wageBudget).clamp(0, 1);
    final overWage = club.wageBudget > 0 && wageBill > club.wageBudget;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          tr('club.title'),
          trailing: TextButton(
            onPressed: () => openFinance(context),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
            ),
            child: Text(tr('club.finances')),
          ),
        ),
        // Profil
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClubBadge(club: club, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    club.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: Fonts.condensed,
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      height: 1.05,
                      color: Chalk.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tr('club.stadium', {
                      'name': club.stadiumName,
                      'capacity': groupThousands(club.capacity),
                    }),
                    style: TextStyle(fontSize: 13, color: Chalk.dim),
                  ),
                  if (league != null)
                    Text(
                      league.name,
                      style: TextStyle(fontSize: 13, color: Chalk.dim),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (brief != null) ...[
          const SizedBox(height: 10),
          Text(
            tr('club.ambition.${brief.ambition.name}'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ],
        const SizedBox(height: 16),
        // Status
        StatStrip(
          children: [
            StatFigure(label: tr('club.position'), value: position),
            StatFigure(
              label: tr('club.reputation'),
              value: '${club.reputation}',
            ),
            StatFigure(label: tr('club.squadSize'), value: '${squad.length}'),
          ],
        ),
        // Ringkasan
        SectionHeader(
          tr('club.summary'),
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 4),
        ),
        _FactRow(tr('club.avgAge'), avgAge.toStringAsFixed(1)),
        _FactRow(tr('club.avgRating'), '$avgRating'),
        _FactRow(tr('club.squadValue'), formatMoney(squadValue)),
        // Keuangan
        SectionHeader(
          tr('club.financeHealth'),
          padding: const EdgeInsets.fromLTRB(0, 20, 0, 8),
        ),
        InkWell(
          onTap: () => openFinance(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StatStrip(
                  children: [
                    StatFigure(
                      label: tr('finance.balance'),
                      value: formatMoney(club.balance),
                      color: club.balance < 0 ? Chalk.red : null,
                    ),
                    StatFigure(
                      label: tr('finance.transferBudget'),
                      value: formatMoney(club.transferBudget),
                      labelLines: 2,
                    ),
                    StatFigure(
                      label: tr('finance.wageBudget'),
                      value: formatMoney(club.wageBudget),
                      labelLines: 2,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: wageUse.toDouble(),
                    minHeight: 6,
                    backgroundColor: Chalk.line,
                    color: overWage ? Chalk.red : Chalk.white,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr('club.wageUse', {
                          'bill': formatMoney(wageBill),
                          'budget': formatMoney(club.wageBudget),
                        }),
                        style: TextStyle(fontSize: 13, color: Chalk.dim),
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 18, color: Chalk.dim),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Chalk.line)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: Chalk.dim))),
          Text(value, style: scoreStyle(size: 20, color: Chalk.white)),
        ],
      ),
    );
  }
}
