import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_actions.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../domain/models/game_models.dart';
import '../../l10n/l10n.dart';

/// Langkah penambahan/pengurangan anggaran (€K).
const _steps = [100, 500, 1000, 5000];

/// Halaman Keuangan: saldo, anggaran transfer dan gaji (bisa ditambah atau
/// dikurangi), serta daftar gaji pemain.
class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  int _step = 500;

  Future<void> _adjust({int transfer = 0, int wage = 0}) {
    final club = ref.read(ourClubProvider);
    if (club == null) return Future.value();
    return GameActions.run(
      ref,
      (e) => e.adjustBudgets(club.id, transferDelta: transfer, wageDelta: wage),
    );
  }

  @override
  Widget build(BuildContext context) {
    final club = ref.watch(ourClubProvider);
    if (club == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('finance.title'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final squad = ref.watch(squadProvider(club.id)).valueOrNull ?? const [];
    final contracts =
        ref.watch(clubContractsProvider(club.id)).valueOrNull ?? const {};
    final wageBill = contracts.values.fold<int>(0, (s, c) => s + c.wage);

    final rows = [...squad]..sort(
      (a, b) =>
          (contracts[b.id]?.wage ?? 0).compareTo(contracts[a.id]?.wage ?? 0),
    );

    // Selisih yang benar-benar bisa dipakai (sisa ruang sampai batas).
    final transferUp = (club.balance - club.transferBudget).clamp(0, _step);
    final transferDown = club.transferBudget.clamp(0, _step);
    final wageDown = (club.wageBudget - wageBill).clamp(0, _step);

    return Scaffold(
      appBar: AppBar(title: Text(tr('finance.title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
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
          SectionHeader(tr('finance.budgets')),
          Row(
            children: [
              Text(tr('finance.step'), style: TextStyle(color: Chalk.dim)),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final s in _steps)
                      ChoiceChip(
                        label: Text(formatMoney(s)),
                        selected: _step == s,
                        onSelected: (_) => setState(() => _step = s),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _BudgetEditor(
            key: const Key('finance_transfer_editor'),
            label: tr('finance.transferBudget'),
            value: formatMoney(club.transferBudget),
            hint: tr('finance.transferHint', {
              'balance': formatMoney(club.balance),
            }),
            onMinus:
                transferDown > 0
                    ? () => _adjust(transfer: -transferDown)
                    : null,
            onPlus: transferUp > 0 ? () => _adjust(transfer: transferUp) : null,
          ),
          _BudgetEditor(
            key: const Key('finance_wage_editor'),
            label: tr('finance.wageBudget'),
            value: formatMoney(club.wageBudget),
            hint: tr('finance.wageHint', {'bill': formatMoney(wageBill)}),
            onMinus: wageDown > 0 ? () => _adjust(wage: -wageDown) : null,
            onPlus: () => _adjust(wage: _step),
          ),
          SectionHeader(
            tr('finance.wages'),
            trailing: Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                tr('finance.wageTotal', {'amount': formatMoney(wageBill)}),
                style: TextStyle(color: Chalk.dim),
              ),
            ),
          ),
          for (final p in rows) _WageRow(player: p, contract: contracts[p.id]),
        ],
      ),
    );
  }
}

class _BudgetEditor extends StatelessWidget {
  const _BudgetEditor({
    super.key,
    required this.label,
    required this.value,
    required this.hint,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final String hint;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Chalk.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(value, style: scoreStyle(size: 28, color: Chalk.white)),
                const SizedBox(height: 2),
                Text(hint, style: TextStyle(fontSize: 12, color: Chalk.dim)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: tr('finance.decrease'),
            onPressed: onMinus,
            icon: const Icon(Icons.remove),
          ),
          const SizedBox(width: 6),
          IconButton.outlined(
            tooltip: tr('finance.increase'),
            onPressed: onPlus,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}

class _WageRow extends StatelessWidget {
  const _WageRow({required this.player, required this.contract});

  final Player player;
  final Contract? contract;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Chalk.line)),
      ),
      child: Row(
        children: [
          PositionBadge(player.position),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  contract == null
                      ? tr('finance.noContract')
                      : tr('finance.until', {
                        'date': formatDate(contract!.endDate),
                      }),
                  style: TextStyle(fontSize: 12, color: Chalk.dim),
                ),
              ],
            ),
          ),
          Text(
            contract == null
                ? '–'
                : tr('finance.perYear', {
                  'amount': formatMoney(contract!.wage),
                }),
            style: scoreStyle(size: 18, color: Chalk.white),
          ),
        ],
      ),
    );
  }
}
