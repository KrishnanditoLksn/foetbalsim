import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/widgets/nation_flag.dart';
import '../../domain/enums/position.dart';
import '../../domain/models/game_models.dart';
import '../../domain/generators/world_generator.dart';
import '../../domain/models/transfer_models.dart';
import '../../domain/transfer/player_search.dart';
import '../../l10n/l10n.dart';

/// Pencarian pemain lintas klub dengan filter dan pengurutan. Dipakai di
/// tab "Cari Pemain" dan di layar penuh.
class PlayerSearchView extends ConsumerStatefulWidget {
  const PlayerSearchView({super.key});

  @override
  ConsumerState<PlayerSearchView> createState() => _PlayerSearchViewState();
}

class _PlayerSearchViewState extends ConsumerState<PlayerSearchView> {
  PlayerSearchFilter _f = const PlayerSearchFilter();

  @override
  Widget build(BuildContext context) {
    final rows = ref.watch(playerSearchRowsProvider);
    final state = ref.watch(gameStateProvider).valueOrNull;
    final leagues = ref.watch(leaguesProvider).valueOrNull ?? const <League>[];
    final now = state?.currentDate ?? WorldGenerator.seasonStart;

    return rows.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error:
          (e, _) =>
              Center(child: Text(tr('player.loadFailed', {'error': '$e'}))),
      data: (all) {
        final result = PlayerSearch.apply(all, _f, now: now);
        final theme = Theme.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: tr('search.hint'),
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                      onChanged:
                          (v) => setState(() => _f = _f.copyWith(query: v)),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    tooltip: tr('search.advanced'),
                    onPressed: () => _openFilters(leagues),
                    icon: Badge(
                      isLabelVisible: _activeFilterCount > 0,
                      label: Text('$_activeFilterCount'),
                      child: const Icon(Icons.tune),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tr('search.allPositions')),
                      selected: _f.position == null && _f.group == null,
                      onSelected: (_) => _onPosition(null),
                    ),
                  ),
                  for (final g in PositionGroup.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(g.label),
                        selected: _f.group == g,
                        onSelected: (_) => _onPosition(g),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  tr('squad.playerCount', {'n': result.length}),
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ),
            Expanded(
              child:
                  result.isEmpty
                      ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            tr('search.noResults'),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                      : ListView.builder(
                        itemCount: result.length,
                        itemBuilder:
                            (context, i) => _SearchTile(row: result[i]),
                      ),
            ),
          ],
        );
      },
    );
  }

  void _onPosition(Object? v) {
    setState(() {
      if (v is Position) {
        _f = _f.copyWith(position: v, clearGroup: true);
      } else if (v is PositionGroup) {
        _f = _f.copyWith(group: v, clearPosition: true);
      } else {
        _f = _f.copyWith(clearPosition: true, clearGroup: true);
      }
    });
  }

  int get _activeFilterCount {
    var n = 0;
    if (_f.position != null) n++;
    if (_f.status != const PlayerSearchFilter().status) n++;
    if (_f.ageMin != null) n++;
    if (_f.ageMax != null) n++;
    if (_f.caMin != null) n++;
    if (_f.caMax != null) n++;
    if (_f.maxMarketValue != null) n++;
    if (_f.leagueId != null) n++;
    return n;
  }

  void _openFilters(List<League> leagues) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder:
          (ctx) => StatefulBuilder(
            builder: (ctx, setSheet) {
              void upd(PlayerSearchFilter f) {
                setState(() => _f = f);
                setSheet(() {});
              }

              return SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    16 + MediaQuery.of(ctx).viewInsets.bottom,
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      DropdownButton<Object?>(
                        value: _f.position ?? _f.group,
                        hint: Text(tr('search.position')),
                        items: [
                          DropdownMenuItem<Object?>(
                            value: null,
                            child: Text(tr('search.allPositions')),
                          ),
                          for (final g in PositionGroup.values)
                            DropdownMenuItem<Object?>(
                              value: g,
                              child: Text(g.label),
                            ),
                          for (final p in Position.values)
                            DropdownMenuItem<Object?>(
                              value: p,
                              child: Text('  ${p.label}'),
                            ),
                        ],
                        onChanged: (v) {
                          _onPosition(v);
                          setSheet(() {});
                        },
                      ),
                      DropdownButton<PlayerSearchStatus>(
                        value: _f.status,
                        items: [
                          for (final s in PlayerSearchStatus.values)
                            DropdownMenuItem(value: s, child: Text(s.label)),
                        ],
                        onChanged: (s) => upd(_f.copyWith(status: s)),
                      ),
                      DropdownButton<PlayerSort>(
                        value: _f.sort,
                        items: [
                          for (final s in PlayerSort.values)
                            DropdownMenuItem(
                              value: s,
                              child: Text(
                                tr('search.sortBy', {'field': s.label}),
                              ),
                            ),
                        ],
                        onChanged: (s) => upd(_f.copyWith(sort: s)),
                      ),
                      IconButton(
                        tooltip:
                            _f.ascending
                                ? tr('search.ascending')
                                : tr('search.descending'),
                        onPressed:
                            () => upd(_f.copyWith(ascending: !_f.ascending)),
                        icon: Icon(
                          _f.ascending
                              ? Icons.arrow_upward
                              : Icons.arrow_downward,
                        ),
                      ),
                      _NumField(
                        label: tr('search.ageMin'),
                        value: _f.ageMin,
                        onChanged:
                            (v) => upd(
                              _f.copyWith(ageMin: v, clearAgeMin: v == null),
                            ),
                      ),
                      _NumField(
                        label: tr('search.ageMax'),
                        value: _f.ageMax,
                        onChanged:
                            (v) => upd(
                              _f.copyWith(ageMax: v, clearAgeMax: v == null),
                            ),
                      ),
                      _NumField(
                        label: tr('search.caMin'),
                        value: _f.caMin,
                        onChanged:
                            (v) => upd(
                              _f.copyWith(caMin: v, clearCaMin: v == null),
                            ),
                      ),
                      _NumField(
                        label: tr('search.caMax'),
                        value: _f.caMax,
                        onChanged:
                            (v) => upd(
                              _f.copyWith(caMax: v, clearCaMax: v == null),
                            ),
                      ),
                      _NumField(
                        label: tr('search.maxValue'),
                        value:
                            _f.maxMarketValue == null
                                ? null
                                : _f.maxMarketValue! ~/ 1000,
                        onChanged:
                            (v) => upd(
                              _f.copyWith(
                                maxMarketValue: v == null ? null : v * 1000,
                                clearMaxValue: v == null,
                              ),
                            ),
                      ),
                      DropdownButton<String?>(
                        value: _f.leagueId,
                        hint: Text(tr('search.league')),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(tr('search.allLeagues')),
                          ),
                          for (final l in leagues)
                            DropdownMenuItem<String?>(
                              value: l.id,
                              child: Text(l.name),
                            ),
                        ],
                        onChanged:
                            (v) => upd(
                              _f.copyWith(leagueId: v, clearLeague: v == null),
                            ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }
}

class _NumField extends StatelessWidget {
  const _NumField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 150,
      child: TextFormField(
        initialValue: value?.toString() ?? '',
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: (t) => onChanged(int.tryParse(t.trim())),
      ),
    );
  }
}

class _SearchTile extends StatelessWidget {
  const _SearchTile({required this.row});

  final PlayerSearchRow row;

  @override
  Widget build(BuildContext context) {
    final p = row.player;
    return ListTile(
      onTap:
          () => Navigator.of(
            context,
          ).pushNamed(AppRoutes.player, arguments: p.id),
      title: Row(
        children: [
          NationFlag(p.nationality, height: 12),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              p.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      subtitle: Text(
        '${p.position.label} · ${p.nationality} · ${row.clubName} · '
        '${tr('common.age', {'n': p.age})}'
        '${row.isForSale ? ' · ${tr('searchStatus.forSale')}' : ''}',
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('CA ${p.currentAbility}'),
          Text(
            formatMoney(p.marketValue),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
