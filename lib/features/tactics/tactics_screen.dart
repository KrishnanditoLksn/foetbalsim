import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_actions.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../domain/enums/tactics.dart';
import '../../domain/match/lineup_builder.dart';
import '../../domain/models/game_models.dart';
import '../../domain/models/match_models.dart';
import '../../l10n/l10n.dart';
import '../match/pitch_2d_painter.dart';
import '../squad/squad_screen.dart';

/// Fase aktif yang sedang dilihat/diatur di layar taktik.
enum TacticsPhase { inPossession, outOfPossession }

/// Layar Taktik mandiri (rute `/tactics`). Isinya sama dengan tab Taktik
/// di layar Skuad.
class TacticsScreen extends StatelessWidget {
  const TacticsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('tactics.title'))),
    body: const TacticsView(),  
  );
}

/// Mengatur taktik dua fase (In Possession & Out of Possession), mentalitas,
/// transisi, instruksi per pemain, 11 starter, dan 7 cadangan. Perubahan
/// langsung disimpan ke save.
class TacticsView extends ConsumerStatefulWidget {
  const TacticsView({super.key});

  @override
  ConsumerState<TacticsView> createState() => _TacticsViewState();
}

class _TacticsViewState extends ConsumerState<TacticsView> {
  TacticsPhase _phase = TacticsPhase.inPossession;

  /// Indeks starter (`0..10`) yang sedang dipilih untuk ditukar. Null = tidak ada.
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final lineup = ref.watch(lineupProvider);
    final tactic = ref.watch(clubTacticProvider).valueOrNull;
    final state = ref.watch(gameStateProvider).valueOrNull;
    final clubs = ref.watch(allClubsMapProvider).valueOrNull ?? const {};
    final club = state?.clubId == null ? null : clubs[state!.clubId!];
    final squad =
        state?.clubId == null
            ? const <Player>[]
            : ref.watch(squadProvider(state!.clubId!)).valueOrNull ??
                const <Player>[];

    return lineup.when(
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error:
          (e, _) =>
              Center(child: Text(tr('squad.loadFailed', {'error': '$e'}))),
      data: (l) {
        final ipFormation = tactic?.formation ?? Formation.f442;
        final oopFormation = tactic?.outOfPossessionFormation;
        final effectiveOop = oopFormation ?? ipFormation;
        final oopSlotOrder = TacticsHelper.resolveOopSlotOrder(
          tactic?.oopSlotOrder ?? TacticsHelper.identitySlotOrder,
          ipFormation,
          oopFormation,
        );
        final mentality = tactic?.mentality ?? Mentality.balanced;
        final mentality0 = mentality;
        final ipTransition = tactic?.ipTransition ?? IpTransition.holdShape;
        final oopTransition = tactic?.oopTransition ?? OopTransition.regroup;
        final ipInstructions = TacticsHelper.normalizeIpInstructions(
          tactic?.ipInstructions ?? TacticsHelper.defaultIpInstructions,
          ipFormation,
        );
        final oopInstructions = TacticsHelper.normalizeOopInstructions(
          tactic?.oopInstructions ?? TacticsHelper.defaultOopInstructions,
          effectiveOop,
          oopSlotOrder,
        );

        final isIp = _phase == TacticsPhase.inPossession;
        final hasSeparateOop = oopFormation != null;
        const pad = EdgeInsets.symmetric(horizontal: 20);

        final dots = _buildPitchDots(
          starters: l.starters,
          ipFormation: ipFormation,
          effectiveOop: effectiveOop,
          oopSlotOrder: oopSlotOrder,
          ipInstructions: ipInstructions,
          oopInstructions: oopInstructions,
          club: club,
        );

        // Simpan dengan nilai sekarang, hanya mengganti yang diberikan.
        Future<void> saveWith({
          Mentality? mentality,
          IpTransition? ipT,
          OopTransition? oopT,
        }) => _saveFull(
          formation: ipFormation,
          oopFormation: oopFormation,
          oopSlotOrder: oopSlotOrder,
          mentality: mentality ?? mentality0,
          ipTransition: ipT ?? ipTransition,
          oopTransition: oopT ?? oopTransition,
          ipInstructions: ipInstructions,
          oopInstructions: oopInstructions,
          starters: l.starters,
          bench: l.bench,
        );

        final shownFormation = isIp ? ipFormation : effectiveOop;

        final usedIds = {
          for (final p in l.starters) p.id,
          for (final p in l.bench) p.id,
        };
        final reserves = [
          for (final p in squad)
            if (!usedIds.contains(p.id)) p,
        ]..sort((a, b) => b.currentAbility.compareTo(a.currentAbility));

        return ListView(
          padding: const EdgeInsets.only(top: 16, bottom: 24),
          children: [
            Padding(
              padding: pad,
              child: _ChalkSegmented<TacticsPhase>(
                key: const Key('tactics_phase_switcher'),
                values: TacticsPhase.values,
                selected: _phase,
                label:
                    (p) =>
                        p == TacticsPhase.inPossession
                            ? tr('tactics.tabIp')
                            : tr('tactics.tabOop'),
                onSelected:
                    (p) => setState(() {
                      _phase = p;
                      _selected = null;
                    }),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: pad,
              child: _FormationRow(
                formation: shownFormation,
                // Fase tanpa bola yang masih mengikuti formasi utama tidak
                // punya formasi sendiri untuk diganti.
                actionKey:
                    isIp
                        ? const Key('tactics_ip_formation_dropdown')
                        : hasSeparateOop
                        ? const Key('tactics_oop_formation_dropdown')
                        : null,
                note:
                    !isIp && !hasSeparateOop
                        ? tr('tactics.oopSyncedHint', {
                          'formation': ipFormation.label,
                        })
                        : null,
                onChange: () async {
                  final f = await _pickFormation(shownFormation);
                  if (f == null) return;
                  if (isIp) {
                    await _changeIpFormation(
                      newIp: f,
                      oopFormation: oopFormation,
                      mentality: mentality0,
                      ipTransition: ipTransition,
                      oopTransition: oopTransition,
                      ipInstructions: ipInstructions,
                      oopInstructions: oopInstructions,
                    );
                  } else {
                    _setOopFormation(
                      newOop: f,
                      ipFormation: ipFormation,
                      mentality: mentality0,
                      ipTransition: ipTransition,
                      oopTransition: oopTransition,
                      ipInstructions: ipInstructions,
                      oopInstructions: oopInstructions,
                      lineup: l,
                    );
                  }
                },
              ),
            ),
            if (!isIp)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 8, 0),
                child: _SeparateOopRow(
                  separate: hasSeparateOop,
                  onToggle:
                      (enabled) => _toggleSeparateOop(
                        enabled: enabled,
                        ipFormation: ipFormation,
                        mentality: mentality0,
                        ipTransition: ipTransition,
                        oopTransition: oopTransition,
                        ipInstructions: ipInstructions,
                        oopInstructions: oopInstructions,
                        lineup: l,
                      ),
                  onReset:
                      oopFormation == null
                          ? null
                          : () => _setOopFormation(
                            newOop: oopFormation,
                            ipFormation: ipFormation,
                            mentality: mentality0,
                            ipTransition: ipTransition,
                            oopTransition: oopTransition,
                            ipInstructions: ipInstructions,
                            oopInstructions: oopInstructions,
                            lineup: l,
                          ),
                ),
              ),
            const SizedBox(height: 12),
            Padding(
              padding: pad,
              child: _ChalkPitch(
                dots: dots,
                selected: _selected,
                onTapDot:
                    (idx) => _openInstructionSheet(
                      index: idx,
                      player: l.starters[idx],
                      ipFormation: ipFormation,
                      oopFormation: oopFormation,
                      oopSlotOrder: oopSlotOrder,
                      mentality: mentality0,
                      ipTransition: ipTransition,
                      oopTransition: oopTransition,
                      ipInstructions: ipInstructions,
                      oopInstructions: oopInstructions,
                      starters: l.starters,
                      bench: l.bench,
                    ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: pad,
              child: _SwapHint(
                active: _selected != null,
                selectedName:
                    _selected == null ? null : l.starters[_selected!].fullName,
                hintText:
                    !isIp && hasSeparateOop
                        ? tr('tactics.oopSwapHint')
                        : tr('tactics.pitchHint'),
                onCancel: () => setState(() => _selected = null),
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: pad,
              child: _MentalityScale(
                value: mentality0,
                onChanged: (m) => saveWith(mentality: m),
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: pad,
              child:
                  isIp
                      ? _TransitionBlock<IpTransition>(
                        title: tr('tactics.onBallWon'),
                        values: IpTransition.values,
                        selected: ipTransition,
                        label: (t) => t.label,
                        description: ipTransition.description,
                        onSelected: (t) => saveWith(ipT: t),
                      )
                      : _TransitionBlock<OopTransition>(
                        title: tr('tactics.onBallLost'),
                        values: OopTransition.values,
                        selected: oopTransition,
                        label: (t) => t.label,
                        description: oopTransition.description,
                        onSelected: (t) => saveWith(oopT: t),
                      ),
            ),
            Padding(
              padding: pad,
              child: SectionHeader(
                tr('tactics.startingXI'),
                trailing: TextButton(
                  onPressed:
                      () => _auto(
                        formation: ipFormation,
                        oopFormation: oopFormation,
                        mentality: mentality0,
                        ipTransition: ipTransition,
                        oopTransition: oopTransition,
                        ipInstructions: ipInstructions,
                        oopInstructions: oopInstructions,
                      ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  ),
                  child: Text(tr('tactics.auto')),
                ),
              ),
            ),
            for (var i = 0; i < l.starters.length; i++)
              _buildStarterCard(
                index: i,
                player: l.starters[i],
                ipFormation: ipFormation,
                oopFormation: oopFormation,
                effectiveOop: effectiveOop,
                oopSlotOrder: oopSlotOrder,
                mentality: mentality,
                ipTransition: ipTransition,
                oopTransition: oopTransition,
                ipInstructions: ipInstructions,
                oopInstructions: oopInstructions,
                lineup: l,
              ),
            Padding(
              padding: pad,
              child: SectionHeader(
                tr('tactics.bench', {
                  'n': l.bench.length,
                  'max': LineupBuilder.benchCount,
                }),
              ),
            ),
            for (var i = 0; i < l.bench.length; i++)
              PlayerListCard(
                player: l.bench[i],
                leading: _SlotLabel('${i + 12}', muted: true),
                onTap:
                    () => _tapBench(
                      benchIndex: i,
                      ipFormation: ipFormation,
                      oopFormation: oopFormation,
                      oopSlotOrder: oopSlotOrder,
                      mentality: mentality,
                      ipTransition: ipTransition,
                      oopTransition: oopTransition,
                      ipInstructions: ipInstructions,
                      oopInstructions: oopInstructions,
                      lineup: l,
                    ),
              ),
            if (reserves.isNotEmpty) ...[
              Padding(
                padding: pad,
                child: SectionHeader(
                  tr('tactics.reserves', {'n': reserves.length}),
                ),
              ),
              for (final p in reserves)
                PlayerListCard(
                  key: Key('tactics_reserve_${p.id}'),
                  player: p,
                  leading: const _SlotLabel('R', muted: true),
                  onTap:
                      () => _tapReserve(
                        reserve: p,
                        ipFormation: ipFormation,
                        oopFormation: oopFormation,
                        oopSlotOrder: oopSlotOrder,
                        mentality: mentality,
                        ipTransition: ipTransition,
                        oopTransition: oopTransition,
                        ipInstructions: ipInstructions,
                        oopInstructions: oopInstructions,
                        lineup: l,
                      ),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStarterCard({
    required int index,
    required Player player,
    required Formation ipFormation,
    required Formation? oopFormation,
    required Formation effectiveOop,
    required List<int> oopSlotOrder,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required ({List<Player> starters, List<Player> bench}) lineup,
  }) {
    final isIp = _phase == TacticsPhase.inPossession;
    final slot =
        isIp
            ? ipFormation.slots[index]
            : effectiveOop.slots[oopSlotOrder[index]];
    final isDefaultInstr =
        isIp
            ? ipInstructions[index] == PlayerIpInstruction.balanced
            : oopInstructions[index] == PlayerOopInstruction.balanced;
    final instrLabel =
        isIp ? ipInstructions[index].label : oopInstructions[index].label;

    final dist =
        oopFormation == null
            ? 0.0
            : TacticsHelper.transitionDistance(
              ipFormation,
              effectiveOop,
              index,
              oopSlotOrder[index],
            );
    final distLevel = TacticsHelper.classifyTransitionDistance(dist);

    void openSheet() => _openInstructionSheet(
      index: index,
      player: player,
      ipFormation: ipFormation,
      oopFormation: oopFormation,
      oopSlotOrder: oopSlotOrder,
      mentality: mentality,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: ipInstructions,
      oopInstructions: oopInstructions,
      starters: lineup.starters,
      bench: lineup.bench,
    );

    return PlayerListCard(
      key: Key('tactics_starter_$index'),
      player: player,
      leading: _SlotLabel(slot.label),
      selected: _selected == index,
      onTap:
          () => _tapStarter(
            index: index,
            ipFormation: ipFormation,
            oopFormation: oopFormation,
            oopSlotOrder: oopSlotOrder,
            mentality: mentality,
            ipTransition: ipTransition,
            oopTransition: oopTransition,
            ipInstructions: ipInstructions,
            oopInstructions: oopInstructions,
            lineup: lineup,
          ),
      footer: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: openSheet,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color:
                    isDefaultInstr
                        ? Chalk.white.withValues(alpha: 0.08)
                        : Chalk.yellow.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color:
                      isDefaultInstr
                          ? Chalk.dim.withValues(alpha: 0.35)
                          : Chalk.yellow.withValues(alpha: 0.65),
                ),
              ),
              child: Text(
                instrLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isDefaultInstr ? Chalk.dim : Chalk.yellow,
                ),
              ),
            ),
          ),
          if (oopFormation != null &&
              distLevel == TransitionDistanceLevel.moderate)
            Text(
              tr('tactics.transitionModerate'),
              style: TextStyle(
                fontSize: 11,
                color: Chalk.yellow.withValues(alpha: 0.85),
              ),
            ),
          if (oopFormation != null &&
              distLevel == TransitionDistanceLevel.extreme)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 14,
                  color: Colors.orangeAccent,
                ),
                const SizedBox(width: 3),
                Text(
                  tr('tactics.transitionExtreme'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.orangeAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
        ],
      ),
      trailing: IconButton(
        key: Key('tactics_instr_btn_$index'),
        icon: Icon(
          Icons.settings_outlined,
          size: 19,
          color: isDefaultInstr ? Chalk.dim : Chalk.yellow,
        ),
        tooltip: tr('tactics.instructionTooltip'),
        visualDensity: VisualDensity.compact,
        onPressed: openSheet,
      ),
    );
  }

  List<PitchDot> _buildPitchDots({
    required List<Player> starters,
    required Formation ipFormation,
    required Formation effectiveOop,
    required List<int> oopSlotOrder,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required Club? club,
  }) {
    final isIp = _phase == TacticsPhase.inPossession;
    final fill = club != null ? colorFromHex(club.primaryColor) : Colors.blue;
    final baseStroke =
        club != null ? colorFromHex(club.secondaryColor) : Colors.white;

    return [
      for (var i = 0; i < starters.length; i++)
        () {
          final slot =
              isIp ? ipFormation.slots[i] : effectiveOop.slots[oopSlotOrder[i]];
          var x = slot.depth;
          final y = slot.lateral;
          final PitchDotIndicator indicator;
          if (isIp) {
            final instr = ipInstructions[i];
            if (instr == PlayerIpInstruction.holdPosition) {
              x = (x - 0.03).clamp(0.04, 0.92);
            }
            indicator = _ipIndicator(instr);
          } else {
            final instr = oopInstructions[i];
            if (instr == PlayerOopInstruction.stayForward) {
              x = (x + 0.05).clamp(0.04, 0.92);
            }
            indicator = _oopIndicator(instr);
          }
          return PitchDot(
            x: x,
            y: y,
            fill: fill,
            stroke: _selected == i ? Chalk.yellow : baseStroke,
            label: '${i + 1}',
            name: _shortName(starters[i]),
            indicator: indicator,
          );
        }(),
    ];
  }

  static PitchDotIndicator _ipIndicator(PlayerIpInstruction instr) =>
      switch (instr) {
        PlayerIpInstruction.balanced => PitchDotIndicator.none,
        PlayerIpInstruction.holdPosition => PitchDotIndicator.holdPosition,
        PlayerIpInstruction.getForward => PitchDotIndicator.getForward,
        PlayerIpInstruction.cutInside => PitchDotIndicator.cutInside,
        PlayerIpInstruction.stayWide => PitchDotIndicator.stayWide,
        PlayerIpInstruction.playmaker => PitchDotIndicator.playmaker,
      };

  static PitchDotIndicator _oopIndicator(PlayerOopInstruction instr) =>
      switch (instr) {
        PlayerOopInstruction.balanced => PitchDotIndicator.none,
        PlayerOopInstruction.holdBlock => PitchDotIndicator.holdBlock,
        PlayerOopInstruction.pressMore => PitchDotIndicator.pressMore,
        PlayerOopInstruction.markTighter => PitchDotIndicator.markTighter,
        PlayerOopInstruction.stayForward => PitchDotIndicator.stayForward,
      };

  static String _shortName(Player p) =>
      p.lastName.length > 9 ? p.lastName.substring(0, 9) : p.lastName;

  void _tapStarter({
    required int index,
    required Formation ipFormation,
    required Formation? oopFormation,
    required List<int> oopSlotOrder,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required ({List<Player> starters, List<Player> bench}) lineup,
  }) {
    final isOopSeparate =
        _phase == TacticsPhase.outOfPossession && oopFormation != null;

    if (_selected == null) {
      setState(() => _selected = index);
      return;
    }
    if (_selected == index) {
      setState(() => _selected = null);
      return;
    }

    final a = _selected!;
    if (isOopSeparate) {
      // Di tab OOP terpisah, tukar dua starter lapangan hanya menukar
      // `oopSlotOrder[a] ↔ oopSlotOrder[index]`. Kiper (indeks 0) terkunci.
      if (a == 0 || index == 0) {
        setState(() => _selected = null);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('tactics.gkLockedOop'))));
        return;
      }
      final newOrder = [...oopSlotOrder];
      final tmp = newOrder[a];
      newOrder[a] = newOrder[index];
      newOrder[index] = tmp;
      final normOop = TacticsHelper.normalizeOopInstructions(
        oopInstructions,
        oopFormation,
        newOrder,
      );
      setState(() => _selected = null);
      _saveFull(
        formation: ipFormation,
        oopFormation: oopFormation,
        oopSlotOrder: newOrder,
        mentality: mentality,
        ipTransition: ipTransition,
        oopTransition: oopTransition,
        ipInstructions: ipInstructions,
        oopInstructions: normOop,
        starters: lineup.starters,
        bench: lineup.bench,
      );
      return;
    }

    final starters = [...lineup.starters];
    final tmp = starters[a];
    starters[a] = starters[index];
    starters[index] = tmp;
    setState(() => _selected = null);
    _saveFull(
      formation: ipFormation,
      oopFormation: oopFormation,
      oopSlotOrder: oopSlotOrder,
      mentality: mentality,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: ipInstructions,
      oopInstructions: oopInstructions,
      starters: starters,
      bench: lineup.bench,
    );
  }

  void _tapBench({
    required int benchIndex,
    required Formation ipFormation,
    required Formation? oopFormation,
    required List<int> oopSlotOrder,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required ({List<Player> starters, List<Player> bench}) lineup,
  }) {
    final sel = _selected;
    if (sel == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('tactics.pickStarterFirst'))));
      return;
    }
    final starters = [...lineup.starters];
    final bench = [...lineup.bench];
    final out = starters[sel];
    starters[sel] = bench[benchIndex];
    bench[benchIndex] = out;
    setState(() => _selected = null);
    _saveFull(
      formation: ipFormation,
      oopFormation: oopFormation,
      oopSlotOrder: oopSlotOrder,
      mentality: mentality,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: ipInstructions,
      oopInstructions: oopInstructions,
      starters: starters,
      bench: bench,
    );
  }

  void _tapReserve({
    required Player reserve,
    required Formation ipFormation,
    required Formation? oopFormation,
    required List<int> oopSlotOrder,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required ({List<Player> starters, List<Player> bench}) lineup,
  }) {
    final sel = _selected;
    if (sel == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('tactics.pickStarterFirst'))));
      return;
    }
    final starters = [...lineup.starters];
    starters[sel] = reserve;
    setState(() => _selected = null);
    _saveFull(
      formation: ipFormation,
      oopFormation: oopFormation,
      oopSlotOrder: oopSlotOrder,
      mentality: mentality,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: ipInstructions,
      oopInstructions: oopInstructions,
      starters: starters,
      bench: lineup.bench,
    );
  }

  Future<void> _changeIpFormation({
    required Formation newIp,
    required Formation? oopFormation,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
  }) async {
    final state = await ref.read(gameStateProvider.future);
    final clubId = state?.clubId;
    if (clubId == null) return;
    final squad = await ref.read(squadProvider(clubId).future);
    final auto = LineupBuilder.auto(squad, newIp);
    final newOrder =
        oopFormation == null
            ? TacticsHelper.identitySlotOrder
            : TacticsHelper.computeOopSlotOrder(newIp, oopFormation);
    final normIp = TacticsHelper.normalizeIpInstructions(ipInstructions, newIp);
    final normOop = TacticsHelper.normalizeOopInstructions(
      oopInstructions,
      oopFormation ?? newIp,
      newOrder,
    );
    await _saveFull(
      formation: newIp,
      oopFormation: oopFormation,
      oopSlotOrder: newOrder,
      mentality: mentality,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: normIp,
      oopInstructions: normOop,
      starters: auto.starters,
      bench: auto.bench,
    );
  }

  Future<void> _auto({
    required Formation formation,
    required Formation? oopFormation,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
  }) async {
    final state = await ref.read(gameStateProvider.future);
    final clubId = state?.clubId;
    if (clubId == null) return;
    final squad = await ref.read(squadProvider(clubId).future);
    final auto = LineupBuilder.auto(squad, formation);
    final newOrder =
        oopFormation == null
            ? TacticsHelper.identitySlotOrder
            : TacticsHelper.computeOopSlotOrder(formation, oopFormation);
    final normOop = TacticsHelper.normalizeOopInstructions(
      oopInstructions,
      oopFormation ?? formation,
      newOrder,
    );
    await _saveFull(
      formation: formation,
      oopFormation: oopFormation,
      oopSlotOrder: newOrder,
      mentality: mentality,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: ipInstructions,
      oopInstructions: normOop,
      starters: auto.starters,
      bench: auto.bench,
    );
  }

  Future<void> _openInstructionSheet({
    required int index,
    required Player player,
    required Formation ipFormation,
    required Formation? oopFormation,
    required List<int> oopSlotOrder,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required List<Player> starters,
    required List<Player> bench,
  }) async {
    final effectiveOop = oopFormation ?? ipFormation;
    final ipSlot = ipFormation.slots[index];
    final oopSlot = effectiveOop.slots[oopSlotOrder[index]];
    final dist =
        oopFormation == null
            ? 0.0
            : TacticsHelper.transitionDistance(
              ipFormation,
              effectiveOop,
              index,
              oopSlotOrder[index],
            );
    final distLevel = TacticsHelper.classifyTransitionDistance(dist);

    var curIp = [...ipInstructions];
    var curOop = [...oopInstructions];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder:
          (ctx) => _PlayerInstructionSheet(
            player: player,
            ipSlot: ipSlot,
            oopSlot: oopSlot,
            hasSeparateOop: oopFormation != null,
            distanceLevel: distLevel,
            initialIp: curIp[index],
            initialOop: curOop[index],
            onChanged: (newIp, newOop) {
              curIp = [...curIp]..[index] = newIp;
              curOop = [...curOop]..[index] = newOop;
              _saveFull(
                formation: ipFormation,
                oopFormation: oopFormation,
                oopSlotOrder: oopSlotOrder,
                mentality: mentality,
                ipTransition: ipTransition,
                oopTransition: oopTransition,
                ipInstructions: curIp,
                oopInstructions: curOop,
                starters: starters,
                bench: bench,
              );
            },
          ),
    );
  }

  /// Lembar pilihan formasi. Mengembalikan formasi baru, atau null bila batal.
  Future<Formation?> _pickFormation(Formation current) {
    final accent = Theme.of(context).colorScheme.primary;
    return showModalBottomSheet<Formation>(
      context: context,
      backgroundColor: Chalk.boardRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder:
          (ctx) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              children: [
                Text(
                  tr('tactics.pickFormation'),
                  style: TextStyle(
                    fontFamily: Fonts.condensed,
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: Chalk.white,
                  ),
                ),
                const SizedBox(height: 6),
                for (final f in Formation.values)
                  InkWell(
                    key: Key('formation_option_${f.name}'),
                    onTap: () => Navigator.of(ctx).pop(f),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: Chalk.line)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          SizedBox(
                            width: 84,
                            child: Text(
                              f.label,
                              style: scoreStyle(
                                size: 26,
                                color: f == current ? accent : Chalk.white,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              tr('tactics.formDesc.${f.name}'),
                              style: TextStyle(color: Chalk.dim),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
    );
  }

  /// Memasang formasi tanpa bola [newOop] dan memetakan ulang slotnya.
  /// Dipakai juga untuk "reset pemetaan" dengan formasi yang sama.
  void _setOopFormation({
    required Formation newOop,
    required Formation ipFormation,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required ({List<Player> starters, List<Player> bench}) lineup,
  }) {
    final newOrder = TacticsHelper.computeOopSlotOrder(ipFormation, newOop);
    _saveFull(
      formation: ipFormation,
      oopFormation: newOop,
      oopSlotOrder: newOrder,
      mentality: mentality,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: ipInstructions,
      oopInstructions: TacticsHelper.normalizeOopInstructions(
        oopInstructions,
        newOop,
        newOrder,
      ),
      starters: lineup.starters,
      bench: lineup.bench,
    );
  }

  /// Menyalakan/mematikan bentuk berbeda saat tanpa bola.
  void _toggleSeparateOop({
    required bool enabled,
    required Formation ipFormation,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required ({List<Player> starters, List<Player> bench}) lineup,
  }) {
    if (enabled) {
      _setOopFormation(
        newOop: ipFormation == Formation.f442 ? Formation.f451 : Formation.f442,
        ipFormation: ipFormation,
        mentality: mentality,
        ipTransition: ipTransition,
        oopTransition: oopTransition,
        ipInstructions: ipInstructions,
        oopInstructions: oopInstructions,
        lineup: lineup,
      );
      return;
    }
    _saveFull(
      formation: ipFormation,
      oopFormation: null,
      oopSlotOrder: TacticsHelper.identitySlotOrder,
      mentality: mentality,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: ipInstructions,
      oopInstructions: TacticsHelper.normalizeOopInstructions(
        oopInstructions,
        ipFormation,
        TacticsHelper.identitySlotOrder,
      ),
      starters: lineup.starters,
      bench: lineup.bench,
    );
  }

  Future<void> _saveFull({
    required Formation formation,
    required Formation? oopFormation,
    required List<int> oopSlotOrder,
    required Mentality mentality,
    required IpTransition ipTransition,
    required OopTransition oopTransition,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
    required List<Player> starters,
    required List<Player> bench,
  }) async {
    final state = await ref.read(gameStateProvider.future);
    final clubId = state?.clubId;
    if (clubId == null) return;
    await GameActions.run(
      ref,
      (engine) => engine.saveTactics(
        ClubTactic(
          clubId: clubId,
          formation: formation,
          mentality: mentality,
          starterIds: [for (final p in starters) p.id],
          subIds: [for (final p in bench) p.id],
          outOfPossessionFormation: oopFormation,
          oopSlotOrder: oopSlotOrder,
          ipTransition: ipTransition,
          oopTransition: oopTransition,
          ipInstructions: ipInstructions,
          oopInstructions: oopInstructions,
        ),
      ),
    );
  }
}

/// Pilihan bersebelahan dengan bingkai kapur. Yang aktif diisi papan
/// terangkat dan bingkainya lebih jelas.
class _ChalkSegmented<T> extends StatelessWidget {
  const _ChalkSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.fontSize = 14,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < values.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _segment(values[i])),
        ],
      ],
    );
  }

  Widget _segment(T v) {
    final on = v == selected;
    return Material(
      color: on ? Chalk.boardRaised : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: on ? Chalk.dim : Chalk.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: on ? null : () => onSelected(v),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          child: Text(
            label(v),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: on ? FontWeight.w600 : FontWeight.w400,
              color: on ? Chalk.white : Chalk.dim,
            ),
          ),
        ),
      ),
    );
  }
}

/// Formasi ditulis besar seperti di papan, diikuti watak singkatnya dan
/// tombol "Ganti".
class _FormationRow extends StatelessWidget {
  const _FormationRow({
    required this.formation,
    required this.onChange,
    this.actionKey,
    this.note,
  });

  final Formation formation;
  final VoidCallback onChange;

  /// Null = formasi tidak bisa diganti dari sini (mengikuti formasi utama).
  final Key? actionKey;

  /// Pengganti watak formasi, mis. "Mengikuti formasi utama (4-3-3)".
  final String? note;

  @override
  Widget build(BuildContext context) {
    final locked = actionKey == null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          formation.label,
          style: scoreStyle(size: 40, color: locked ? Chalk.dim : Chalk.white),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            note ?? tr('tactics.formDesc.${formation.name}'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Chalk.dim),
          ),
        ),
        if (!locked)
          TextButton(
            key: actionKey,
            onPressed: onChange,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.only(left: 8),
              minimumSize: const Size(0, 36),
            ),
            child: Text(tr('tactics.change')),
          ),
      ],
    );
  }
}

/// Saklar "Bentuk berbeda saat bertahan" dan tombol reset pemetaan.
class _SeparateOopRow extends StatelessWidget {
  const _SeparateOopRow({
    required this.separate,
    required this.onToggle,
    required this.onReset,
  });

  final bool separate;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            tr('tactics.separateOopToggle'),
            style: TextStyle(
              color: Chalk.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
        if (onReset != null)
          TextButton(
            key: const Key('tactics_reset_oop_btn'),
            onPressed: onReset,
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            child: Text(tr('tactics.resetOopMapping')),
          ),
        Switch(
          key: const Key('tactics_separate_oop_switch'),
          value: separate,
          onChanged: onToggle,
        ),
      ],
    );
  }
}

/// Papan taktik tegak: garis lapangan kapur di papan gelap, gawang kita di
/// bawah. Pemain = lingkaran warna aksen bernomor (kiper kuning) dengan nama
/// di bawahnya; berpindah halus saat formasi atau fase berganti.
class _ChalkPitch extends StatelessWidget {
  const _ChalkPitch({
    required this.dots,
    required this.selected,
    required this.onTapDot,
  });

  final List<PitchDot> dots;
  final int? selected;
  final ValueChanged<int> onTapDot;

  static const _inset = 12.0;

  // Ruang ekstra agar lingkaran dan nama kiper/penyerang tidak terpotong.
  static const _padTop = 30.0;
  static const _padBottom = 50.0;
  static const _dot = 30.0;
  static const _labelW = 84.0;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final h = w * 1.25;
        Offset centre(PitchDot d) => Offset(
          _inset + d.y * (w - 2 * _inset),
          _padTop + (1 - d.x) * (h - _padTop - _padBottom),
        );
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: Chalk.boardDeep,
                    child: CustomPaint(
                      painter: _ChalkPitchPainter(
                        Chalk.white.withValues(alpha: 0.28),
                      ),
                    ),
                  ),
                ),
                for (var i = 0; i < dots.length; i++)
                  AnimatedPositioned(
                    key: ValueKey('chalk_dot_$i'),
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeInOutCubic,
                    left: centre(dots[i]).dx - _labelW / 2,
                    top: centre(dots[i]).dy - _dot / 2,
                    width: _labelW,
                    child: _ChalkPlayer(
                      dot: dots[i],
                      goalkeeper: i == 0,
                      selected: selected == i,
                      accent: accent,
                      onTap: () => onTapDot(i),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ChalkPlayer extends StatelessWidget {
  const _ChalkPlayer({
    required this.dot,
    required this.goalkeeper,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final PitchDot dot;
  final bool goalkeeper;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  bool get _runsForward =>
      dot.indicator == PitchDotIndicator.getForward ||
      dot.indicator == PitchDotIndicator.stayForward;

  @override
  Widget build(BuildContext context) {
    final fill = goalkeeper ? Chalk.yellow : accent;
    final ring = goalkeeper ? Chalk.white : Chalk.yellow;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: _ChalkPitch._dot,
            height: _ChalkPitch._dot,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border:
                        selected ? Border.all(color: ring, width: 2.5) : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    dot.label,
                    style: scoreStyle(size: 15, color: AppTheme.onColor(fill)),
                  ),
                ),
                // Instruksi lari ke depan: panah kapur putus-putus.
                if (_runsForward)
                  Positioned(
                    left: 26,
                    top: -16,
                    child: CustomPaint(
                      size: const Size(26, 18),
                      painter: _RunArrowPainter(
                        Chalk.white.withValues(alpha: 0.6),
                      ),
                    ),
                  )
                // Instruksi lain: titik kapur kuning di bahu lingkaran.
                else if (dot.indicator != PitchDotIndicator.none)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: Chalk.yellow,
                        shape: BoxShape.circle,
                        border: Border.all(color: Chalk.boardDeep, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          if (dot.name != null)
            // Latar papan tipis agar nama tidak tertimpa garis lapangan.
            DecoratedBox(
              decoration: BoxDecoration(
                color: Chalk.boardDeep.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Text(
                  dot.name!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: Chalk.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Garis lapangan tegak: batas, garis tengah, lingkaran tengah, kotak
/// penalti, dan kotak gawang di atas dan bawah.
class _ChalkPitchPainter extends CustomPainter {
  _ChalkPitchPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
    final s = size.width / 320; // skala terhadap papan desain 320 × 400
    const i = _ChalkPitch._inset;
    final w = size.width, h = size.height;
    canvas.drawRect(Rect.fromLTRB(i, i, w - i, h - i), p);
    canvas.drawLine(Offset(i, h / 2), Offset(w - i, h / 2), p);
    canvas.drawCircle(Offset(w / 2, h / 2), 40 * s, p);
    final boxW = 160 * s, boxH = 62 * s, sixW = 72 * s, sixH = 24 * s;
    canvas.drawRect(Rect.fromLTWH((w - boxW) / 2, i, boxW, boxH), p);
    canvas.drawRect(Rect.fromLTWH((w - boxW) / 2, h - i - boxH, boxW, boxH), p);
    canvas.drawRect(Rect.fromLTWH((w - sixW) / 2, i, sixW, sixH), p);
    canvas.drawRect(Rect.fromLTWH((w - sixW) / 2, h - i - sixH, sixW, sixH), p);
  }

  @override
  bool shouldRepaint(_ChalkPitchPainter old) => old.color != color;
}

/// Panah lari putus-putus ke kanan atas.
class _RunArrowPainter extends CustomPainter {
  _RunArrowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p =
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round;
    final path =
        Path()
          ..moveTo(1, size.height - 1)
          ..quadraticBezierTo(
            size.width * 0.45,
            size.height * 0.75,
            size.width - 3,
            3,
          );
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, (d + 3.5).clamp(0, m.length)), p);
      }
    }
    final tip = Offset(size.width - 3, 3);
    canvas.drawLine(tip, tip + const Offset(-7, 0), p);
    canvas.drawLine(tip, tip + const Offset(-1, 7), p);
  }

  @override
  bool shouldRepaint(_RunArrowPainter old) => old.color != color;
}

/// Skala mentalitas: deretan coretan dari bertahan ke menyerang, terisi
/// sampai pilihan sekarang. Ketuk salah satu coretan untuk memilih.
class _MentalityScale extends StatelessWidget {
  const _MentalityScale({required this.value, required this.onChanged});

  final Mentality value;
  final ValueChanged<Mentality> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    const steps = Mentality.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                tr('tactics.mentality'),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Chalk.white,
                ),
              ),
            ),
            Text(value.label, style: scoreStyle(size: 18, color: accent)),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: steps[i] == value,
                  label: steps[i].label,
                  child: GestureDetector(
                    key: Key('mentality_${steps[i].name}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(steps[i]),
                    // Area ketuk 28 dp, coretannya sendiri 6 dp.
                    child: SizedBox(
                      height: 28,
                      child: Center(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: 6,
                          decoration: BoxDecoration(
                            color: i <= value.index ? accent : Chalk.line,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              steps.first.label,
              style: TextStyle(fontSize: 12, color: Chalk.dim),
            ),
            Text(
              steps.last.label,
              style: TextStyle(fontSize: 12, color: Chalk.dim),
            ),
          ],
        ),
      ],
    );
  }
}

/// Perilaku transisi satu fase: judul, pilihan berbingkai kapur, dan
/// penjelasan singkat pilihan yang aktif.
class _TransitionBlock<T> extends StatelessWidget {
  const _TransitionBlock({
    required this.title,
    required this.values,
    required this.selected,
    required this.label,
    required this.description,
    required this.onSelected,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final String description;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w600, color: Chalk.white),
        ),
        const SizedBox(height: 10),
        _ChalkSegmented<T>(
          values: values,
          selected: selected,
          label: label,
          onSelected: onSelected,
          fontSize: 13,
        ),
        const SizedBox(height: 8),
        Text(description, style: TextStyle(fontSize: 13, color: Chalk.dim)),
      ],
    );
  }
}

/// Bottom sheet ringkas untuk mengatur instruksi IP dan OOP satu pemain.
class _PlayerInstructionSheet extends StatefulWidget {
  const _PlayerInstructionSheet({
    required this.player,
    required this.ipSlot,
    required this.oopSlot,
    required this.hasSeparateOop,
    required this.distanceLevel,
    required this.initialIp,
    required this.initialOop,
    required this.onChanged,
  });

  final Player player;
  final FormationSlot ipSlot;
  final FormationSlot oopSlot;
  final bool hasSeparateOop;
  final TransitionDistanceLevel distanceLevel;
  final PlayerIpInstruction initialIp;
  final PlayerOopInstruction initialOop;
  final void Function(PlayerIpInstruction ip, PlayerOopInstruction oop)
  onChanged;

  @override
  State<_PlayerInstructionSheet> createState() =>
      _PlayerInstructionSheetState();
}

class _PlayerInstructionSheetState extends State<_PlayerInstructionSheet> {
  late PlayerIpInstruction _ip;
  late PlayerOopInstruction _oop;

  @override
  void initState() {
    super.initState();
    _ip = widget.initialIp;
    _oop = widget.initialOop;
  }

  @override
  Widget build(BuildContext context) {
    final ipOptions = TacticsHelper.validIpInstructions(widget.ipSlot);
    final oopOptions = TacticsHelper.validOopInstructions(widget.oopSlot);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PositionBadge(widget.player.position),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.player.fullName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        tr('tactics.slotMapping', {
                          'ip': widget.ipSlot.label,
                          'oop': widget.oopSlot.label,
                        }),
                        style: TextStyle(color: Chalk.dim, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            if (widget.hasSeparateOop &&
                widget.distanceLevel != TransitionDistanceLevel.normal) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: (widget.distanceLevel ==
                              TransitionDistanceLevel.extreme
                          ? Colors.orangeAccent
                          : Chalk.yellow)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color:
                          widget.distanceLevel ==
                                  TransitionDistanceLevel.extreme
                              ? Colors.orangeAccent
                              : Chalk.yellow,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.distanceLevel == TransitionDistanceLevel.extreme
                            ? tr('tactics.transitionExtreme')
                            : tr('tactics.transitionModerate'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color:
                              widget.distanceLevel ==
                                      TransitionDistanceLevel.extreme
                                  ? Colors.orangeAccent
                                  : Chalk.yellow,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              tr('tactics.inPossessionLabel'),
              style: TextStyle(
                color: Chalk.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final opt in ipOptions)
                  ChoiceChip(
                    key: Key('instr_ip_${opt.name}'),
                    label: Text(opt.label),
                    selected: _ip == opt,
                    onSelected: (_) {
                      setState(() => _ip = opt);
                      widget.onChanged(_ip, _oop);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _ip.description,
              style: TextStyle(color: Chalk.dim, fontSize: 12),
            ),
            const SizedBox(height: 14),
            Text(
              tr('tactics.outOfPossessionLabel'),
              style: TextStyle(
                color: Chalk.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final opt in oopOptions)
                  ChoiceChip(
                    key: Key('instr_oop_${opt.name}'),
                    label: Text(opt.label),
                    selected: _oop == opt,
                    onSelected: (_) {
                      setState(() => _oop = opt);
                      widget.onChanged(_ip, _oop);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _oop.description,
              style: TextStyle(color: Chalk.dim, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

/// Petunjuk tukar pemain; berubah menjadi kapur kuning saat mode tukar aktif.
class _SwapHint extends StatelessWidget {
  const _SwapHint({
    required this.active,
    required this.selectedName,
    required this.hintText,
    required this.onCancel,
  });

  final bool active;
  final String? selectedName;
  final String hintText;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    if (!active) {
      return Text(hintText, style: TextStyle(color: Chalk.dim, fontSize: 14));
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: Chalk.yellow.withValues(alpha: 0.14),
        border: Border(left: BorderSide(color: Chalk.yellow, width: 4)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tr('tactics.swapping', {'name': selectedName}),
              style: TextStyle(
                color: Chalk.yellow,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onCancel,
            style: TextButton.styleFrom(foregroundColor: Chalk.yellow),
            child: Text(tr('common.cancel')),
          ),
        ],
      ),
    );
  }
}

/// Label slot formasi (mis. `DC`) atau nomor cadangan.
class _SlotLabel extends StatelessWidget {
  const _SlotLabel(this.text, {this.muted = false});

  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      child: Text(
        text,
        style: TextStyle(
          fontFamily: Fonts.condensed,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: muted ? Chalk.dim : Chalk.white,
        ),
      ),
    );
  }
}
