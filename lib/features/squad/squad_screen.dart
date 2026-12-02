import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../core/widgets/nation_flag.dart';
import '../../domain/enums/position.dart';
import '../../domain/models/game_models.dart';
import '../../l10n/l10n.dart';
import '../tactics/tactics_screen.dart';

/// Tab Skuad: daftar pemain dan taktik dalam satu tempat.
class SquadScreen extends StatelessWidget {
  const SquadScreen({super.key, this.initialTab = 0});

  /// 0 = Daftar Skuad, 1 = Taktik.
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: const Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SquadHeader(),
            Expanded(
              child: TabBarView(children: [SquadListView(), TacticsView()]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kepala Skuad di papan: judul besar, ringkasan skuad, dan dua sub-tab
/// bergaris kapur warna aksen.
class _SquadHeader extends ConsumerWidget {
  const _SquadHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubId = ref.watch(gameStateProvider).valueOrNull?.clubId;
    final squad =
        clubId == null
            ? null
            : ref.watch(squadProvider(clubId)).valueOrNull;
    final avg =
        squad == null || squad.isEmpty
            ? null
            : (squad.fold<int>(0, (s, p) => s + p.currentAbility) /
                    squad.length)
                .round();
    final top = MediaQuery.paddingOf(context).top;

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Chalk.line)),
      ),
      padding: EdgeInsets.only(top: top + 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              tr('nav.squad'),
              style: TextStyle(
                fontFamily: Fonts.condensed,
                fontSize: 34,
                height: 1.05,
                fontWeight: FontWeight.w700,
                color: Chalk.white,
              ),
            ),
          ),
          if (avg != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
              child: Text(
                tr('squad.summary', {'n': squad!.length, 'ca': avg}),
                style: TextStyle(fontSize: 13, color: Chalk.dim),
              ),
            ),
          const SizedBox(height: 16),
          const _ChalkTabs(),
        ],
      ),
    );
  }
}

/// Sub-tab teks dengan coretan aksen 28 × 3 di bawah yang aktif. Mengikuti
/// [DefaultTabController], termasuk saat halaman digeser.
class _ChalkTabs extends StatelessWidget {
  const _ChalkTabs();

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    final accent = Theme.of(context).colorScheme.primary;
    final labels = [tr('squad.tabList'), tr('squad.tabTactics')];

    return AnimatedBuilder(
      animation: controller.animation!,
      builder: (context, _) {
        final active = controller.animation!.value.round();
        return Padding(
          padding: const EdgeInsets.only(left: 8),
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                InkWell(
                  onTap: () => controller.animateTo(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          labels[i],
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: i == active ? Chalk.white : Chalk.dim,
                          ),
                        ),
                        const SizedBox(height: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 28,
                          height: 3,
                          color: i == active ? accent : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

enum _SortField {
  ca,
  condition,
  age,
  value,
  name,
  position;

  // `this.` wajib: nilai enum `name` di atas menutupi getter `Enum.name`.
  String get label => tr('squad.sort.${this.name}');
}

/// Daftar skuad seperti lembar susunan pemain: filter posisi, urutan, dan
/// satu baris per pemain.
class SquadListView extends ConsumerStatefulWidget {
  const SquadListView({super.key});

  @override
  ConsumerState<SquadListView> createState() => _SquadListViewState();
}

class _SquadListViewState extends ConsumerState<SquadListView> {
  _SortField _sortField = _SortField.ca;
  bool _ascending = false;
  PositionGroup? _group; // null = semua posisi

  void _sortBy(_SortField field) {
    setState(() {
      if (_sortField == field) {
        _ascending = !_ascending;
      } else {
        _sortField = field;
        _ascending = field == _SortField.name || field == _SortField.position;
      }
    });
  }

  List<Player> _applySortAndFilter(List<Player> input) {
    final list =
        input
            .where((p) => _group == null || p.position.group == _group)
            .toList();

    int compare(Player a, Player b) => switch (_sortField) {
      _SortField.position => a.position.index.compareTo(b.position.index),
      _SortField.name => a.fullName.compareTo(b.fullName),
      _SortField.age => a.age.compareTo(b.age),
      _SortField.ca => a.currentAbility.compareTo(b.currentAbility),
      _SortField.condition => a.condition.compareTo(b.condition),
      _SortField.value => a.marketValue.compareTo(b.marketValue),
    };

    list.sort((a, b) => _ascending ? compare(a, b) : compare(b, a));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final clubId = ref.watch(gameStateProvider).valueOrNull?.clubId;
    if (clubId == null) return Center(child: Text(tr('common.noClub')));
    final squad = ref.watch(squadProvider(clubId));

    return squad.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error:
          (e, _) =>
              Center(child: Text(tr('squad.loadFailed', {'error': '$e'}))),
      data: (players) {
        final rows = _applySortAndFilter(players);
        return Column(
          children: [
            _FilterBar(
              group: _group,
              counts: {
                for (final g in PositionGroup.values)
                  g: players.where((p) => p.position.group == g).length,
              },
              total: players.length,
              onGroup: (g) => setState(() => _group = g),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('squad.playerCount', {'n': rows.length}),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Chalk.dim, fontSize: 13),
                    ),
                  ),
                  _SortMenu(
                    field: _sortField,
                    ascending: _ascending,
                    onSelected: _sortBy,
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: rows.length,
                separatorBuilder: (_, _) => const Divider(indent: 20),
                itemBuilder:
                    (context, i) => PlayerListCard(
                      player: rows[i],
                      onTap:
                          () => Navigator.of(
                            context,
                          ).pushNamed(AppRoutes.player, arguments: rows[i].id),
                    ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.group,
    required this.counts,
    required this.total,
    required this.onGroup,
  });

  final PositionGroup? group;
  final Map<PositionGroup, int> counts;
  final int total;
  final ValueChanged<PositionGroup?> onGroup;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          ChoiceChip(
            label: Text('${tr('searchStatus.all')} ($total)'),
            selected: group == null,
            showCheckmark: false,
            onSelected: (_) => onGroup(null),
          ),
          for (final g in PositionGroup.values) ...[
            const SizedBox(width: 6),
            ChoiceChip(
              label: Text('${positionGroupShort(g)} (${counts[g] ?? 0})'),
              selected: group == g,
              showCheckmark: false,
              side: BorderSide(
                color:
                    group == g
                        ? positionColor(g)
                        : Theme.of(context).colorScheme.outlineVariant,
              ),
              selectedColor: positionColor(g).withValues(alpha: 0.18),
              onSelected: (_) => onGroup(group == g ? null : g),
            ),
          ],
        ],
      ),
    );
  }
}

class _SortMenu extends StatelessWidget {
  const _SortMenu({
    required this.field,
    required this.ascending,
    required this.onSelected,
  });

  final _SortField field;
  final bool ascending;
  final ValueChanged<_SortField> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_SortField>(
      tooltip: tr('squad.changeSort'),
      onSelected: onSelected,
      itemBuilder:
          (_) => [
            for (final f in _SortField.values)
              CheckedPopupMenuItem(
                value: f,
                checked: f == field,
                child: Text(tr('squad.sortBy', {'field': f.label})),
              ),
          ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                tr('squad.sortBy', {'field': field.label}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              ascending ? Icons.arrow_upward : Icons.arrow_downward,
              size: 16,
              color: Chalk.dim,
            ),
          ],
        ),
      ),
    );
  }
}

/// Satu baris pemain: posisi, nama dan usia, kondisi, kemampuan (CA), dan
/// nilai pasar.
class PlayerListCard extends StatelessWidget {
  const PlayerListCard({
    super.key,
    required this.player,
    this.onTap,
    this.leading,
    this.footer,
    this.trailing,
    this.selected = false,
  });

  final Player player;
  final VoidCallback? onTap;

  /// Widget tambahan sebelum [PositionBadge] (mis. label slot formasi).
  final Widget? leading;

  /// Widget tambahan di bawah baris usia/kondisi (mis. chip instruksi taktik).
  final Widget? footer;

  /// Widget tambahan di sisi kanan setelah rating & nilai pasar (mis. tombol ⚙).
  final Widget? trailing;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = player;
    final accent = Theme.of(context).colorScheme.primary;
    return Material(
      color: selected ? accent.withValues(alpha: 0.16) : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: selected ? accent : Colors.transparent,
                width: 4,
              ),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 20, 10),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 6)],
              PositionBadge(p.position),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (p.isTransferListed) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: tr('squad.onTransferList'),
                            child: Icon(
                              Icons.sell_outlined,
                              size: 15,
                              color: Chalk.yellow,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Wrap: di baris sempit (mis. taktik) bar turun ke baris
                    // berikutnya alih-alih overflow.
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        NationFlag(
                          p.nationality,
                          height: 12,
                          showCode: true,
                          codeStyle: TextStyle(
                            color: Chalk.dim,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          tr('common.age', {'n': p.age}),
                          style: TextStyle(
                            color: Chalk.dim,
                            fontSize: 13,
                          ),
                        ),
                        ConditionBar(p.condition, width: 40),
                      ],
                    ),
                    if (footer != null) ...[
                      const SizedBox(height: 6),
                      footer!,
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  RatingPill(p.currentAbility),
                  const SizedBox(height: 3),
                  Text(
                    formatMoney(p.marketValue),
                    style: TextStyle(
                      color: Chalk.dim,
                      fontSize: 12,
                      fontFeatures: tabular,
                    ),
                  ),
                ],
              ),
              if (trailing != null) ...[
                const SizedBox(width: 4),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
