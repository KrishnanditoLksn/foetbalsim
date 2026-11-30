import 'dart:ui' show lerpDouble;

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

        return ListView(
          padding: const EdgeInsets.only(top: 14, bottom: 24),
          children: [
            Padding(
              padding: pad,
              child: _TopBar(
                mentality: mentality,
                onMentality:
                    (m) => _saveFull(
                      formation: ipFormation,
                      oopFormation: oopFormation,
                      oopSlotOrder: oopSlotOrder,
                      mentality: m,
                      ipTransition: ipTransition,
                      oopTransition: oopTransition,
                      ipInstructions: ipInstructions,
                      oopInstructions: oopInstructions,
                      starters: l.starters,
                      bench: l.bench,
                    ),
                onAuto:
                    () => _auto(
                      formation: ipFormation,
                      oopFormation: oopFormation,
                      mentality: mentality,
                      ipTransition: ipTransition,
                      oopTransition: oopTransition,
                      ipInstructions: ipInstructions,
                      oopInstructions: oopInstructions,
                    ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: pad,
              child: SegmentedButton<TacticsPhase>(
                key: const Key('tactics_phase_switcher'),
                segments: [
                  ButtonSegment(
                    value: TacticsPhase.inPossession,
                    label: Text(tr('tactics.tabIp')),
                  ),
                  ButtonSegment(
                    value: TacticsPhase.outOfPossession,
                    label: Text(tr('tactics.tabOop')),
                  ),
                ],
                selected: {_phase},
                onSelectionChanged: (s) {
                  setState(() {
                    _phase = s.first;
                    _selected = null;
                  });
                },
                showSelectedIcon: false,
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: pad,
              child:
                  isIp
                      ? _IpPhaseControls(
                        formation: ipFormation,
                        transition: ipTransition,
                        onFormation:
                            (f) => _changeIpFormation(
                              newIp: f,
                              oopFormation: oopFormation,
                              mentality: mentality,
                              ipTransition: ipTransition,
                              oopTransition: oopTransition,
                              ipInstructions: ipInstructions,
                              oopInstructions: oopInstructions,
                            ),
                        onTransition:
                            (t) => _saveFull(
                              formation: ipFormation,
                              oopFormation: oopFormation,
                              oopSlotOrder: oopSlotOrder,
                              mentality: mentality,
                              ipTransition: t,
                              oopTransition: oopTransition,
                              ipInstructions: ipInstructions,
                              oopInstructions: oopInstructions,
                              starters: l.starters,
                              bench: l.bench,
                            ),
                      )
                      : _OopPhaseControls(
                        ipFormation: ipFormation,
                        oopFormation: oopFormation,
                        transition: oopTransition,
                        onToggleSeparate: (enabled) {
                          if (enabled) {
                            final defaultOop =
                                ipFormation == Formation.f442
                                    ? Formation.f451
                                    : Formation.f442;
                            final newOrder = TacticsHelper.computeOopSlotOrder(
                              ipFormation,
                              defaultOop,
                            );
                            final normOop =
                                TacticsHelper.normalizeOopInstructions(
                                  oopInstructions,
                                  defaultOop,
                                  newOrder,
                                );
                            _saveFull(
                              formation: ipFormation,
                              oopFormation: defaultOop,
                              oopSlotOrder: newOrder,
                              mentality: mentality,
                              ipTransition: ipTransition,
                              oopTransition: oopTransition,
                              ipInstructions: ipInstructions,
                              oopInstructions: normOop,
                              starters: l.starters,
                              bench: l.bench,
                            );
                          } else {
                            final normOop =
                                TacticsHelper.normalizeOopInstructions(
                                  oopInstructions,
                                  ipFormation,
                                  TacticsHelper.identitySlotOrder,
                                );
                            _saveFull(
                              formation: ipFormation,
                              oopFormation: null,
                              oopSlotOrder: TacticsHelper.identitySlotOrder,
                              mentality: mentality,
                              ipTransition: ipTransition,
                              oopTransition: oopTransition,
                              ipInstructions: ipInstructions,
                              oopInstructions: normOop,
                              starters: l.starters,
                              bench: l.bench,
                            );
                          }
                        },
                        onOopFormation: (newOop) {
                          final newOrder = TacticsHelper.computeOopSlotOrder(
                            ipFormation,
                            newOop,
                          );
                          final normOop =
                              TacticsHelper.normalizeOopInstructions(
                                oopInstructions,
                                newOop,
                                newOrder,
                              );
                          _saveFull(
                            formation: ipFormation,
                            oopFormation: newOop,
                            oopSlotOrder: newOrder,
                            mentality: mentality,
                            ipTransition: ipTransition,
                            oopTransition: oopTransition,
                            ipInstructions: ipInstructions,
                            oopInstructions: normOop,
                            starters: l.starters,
                            bench: l.bench,
                          );
                        },
                        onResetMapping: () {
                          if (oopFormation == null) return;
                          final newOrder = TacticsHelper.computeOopSlotOrder(
                            ipFormation,
                            oopFormation,
                          );
                          final normOop =
                              TacticsHelper.normalizeOopInstructions(
                                oopInstructions,
                                oopFormation,
                                newOrder,
                              );
                          _saveFull(
                            formation: ipFormation,
                            oopFormation: oopFormation,
                            oopSlotOrder: newOrder,
                            mentality: mentality,
                            ipTransition: ipTransition,
                            oopTransition: oopTransition,
                            ipInstructions: ipInstructions,
                            oopInstructions: normOop,
                            starters: l.starters,
                            bench: l.bench,
                          );
                        },
                        onTransition:
                            (t) => _saveFull(
                              formation: ipFormation,
                              oopFormation: oopFormation,
                              oopSlotOrder: oopSlotOrder,
                              mentality: mentality,
                              ipTransition: ipTransition,
                              oopTransition: t,
                              ipInstructions: ipInstructions,
                              oopInstructions: oopInstructions,
                              starters: l.starters,
                              bench: l.bench,
                            ),
                      ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: pad,
              child: _AnimatedTacticsPitch(
                dots: dots,
                onTapDot:
                    (idx) => _openInstructionSheet(
                      index: idx,
                      player: l.starters[idx],
                      ipFormation: ipFormation,
                      oopFormation: oopFormation,
                      oopSlotOrder: oopSlotOrder,
                      mentality: mentality,
                      ipTransition: ipTransition,
                      oopTransition: oopTransition,
                      ipInstructions: ipInstructions,
                      oopInstructions: oopInstructions,
                      starters: l.starters,
                      bench: l.bench,
                    ),
              ),
            ),
            const SizedBox(height: 12),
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
            Padding(
              padding: pad,
              child: SectionHeader(tr('tactics.startingXI')),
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
              isIp
                  ? ipFormation.slots[i]
                  : effectiveOop.slots[oopSlotOrder[i]];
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

/// Kontrol bagian atas: Mentalitas & tombol Auto XI.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.mentality,
    required this.onMentality,
    required this.onAuto,
  });

  final Mentality mentality;
  final ValueChanged<Mentality> onMentality;
  final VoidCallback onAuto;

  @override
  Widget build(BuildContext context) {
    final label = TextStyle(color: Chalk.dim, fontSize: 13);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(tr('tactics.mentality'), style: label)),
            OutlinedButton(onPressed: onAuto, child: Text(tr('tactics.auto'))),
          ],
        ),
        const SizedBox(height: 6),
        SegmentedButton<Mentality>(
          segments: [
            for (final m in Mentality.values)
              ButtonSegment(value: m, label: Text(m.label)),
          ],
          selected: {mentality},
          onSelectionChanged: (s) => onMentality(s.first),
          showSelectedIcon: false,
        ),
      ],
    );
  }
}

/// Kontrol khusus tab In Possession: Formasi IP & Transisi Merebut Bola.
class _IpPhaseControls extends StatelessWidget {
  const _IpPhaseControls({
    required this.formation,
    required this.transition,
    required this.onFormation,
    required this.onTransition,
  });

  final Formation formation;
  final IpTransition transition;
  final ValueChanged<Formation> onFormation;
  final ValueChanged<IpTransition> onTransition;

  @override
  Widget build(BuildContext context) {
    final label = TextStyle(color: Chalk.dim, fontSize: 13);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('tactics.ipFormation'), style: label),
        DropdownButton<Formation>(
          key: const Key('tactics_ip_formation_dropdown'),
          value: formation,
          isExpanded: true,
          underline: Divider(color: Chalk.dim),
          style: TextStyle(
            fontFamily: Fonts.condensed,
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: Chalk.white,
            fontFeatures: tabular,
          ),
          items: [
            for (final f in Formation.values)
              DropdownMenuItem(value: f, child: Text(f.label)),
          ],
          onChanged: (f) {
            if (f != null) onFormation(f);
          },
        ),
        const SizedBox(height: 10),
        Text(tr('tactics.onBallWon'), style: label),
        const SizedBox(height: 6),
        SegmentedButton<IpTransition>(
          segments: [
            for (final t in IpTransition.values)
              ButtonSegment(value: t, label: Text(t.label)),
          ],
          selected: {transition},
          onSelectionChanged: (s) => onTransition(s.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 4),
        Text(
          transition.description,
          style: TextStyle(color: Chalk.dim, fontSize: 12),
        ),
      ],
    );
  }
}

/// Kontrol khusus tab Out of Possession: Toggle formasi terpisah, Formasi OOP,
/// Reset pemetaan, dan Transisi Kehilangan Bola.
class _OopPhaseControls extends StatelessWidget {
  const _OopPhaseControls({
    required this.ipFormation,
    required this.oopFormation,
    required this.transition,
    required this.onToggleSeparate,
    required this.onOopFormation,
    required this.onResetMapping,
    required this.onTransition,
  });

  final Formation ipFormation;
  final Formation? oopFormation;
  final OopTransition transition;
  final ValueChanged<bool> onToggleSeparate;
  final ValueChanged<Formation> onOopFormation;
  final VoidCallback onResetMapping;
  final ValueChanged<OopTransition> onTransition;

  @override
  Widget build(BuildContext context) {
    final label = TextStyle(color: Chalk.dim, fontSize: 13);
    final isSeparate = oopFormation != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: const Key('tactics_separate_oop_switch'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(
            tr('tactics.separateOopToggle'),
            style: TextStyle(
              color: Chalk.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          value: isSeparate,
          onChanged: onToggleSeparate,
        ),
        if (isSeparate) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('tactics.oopFormation'), style: label),
                    DropdownButton<Formation>(
                      key: const Key('tactics_oop_formation_dropdown'),
                      value: oopFormation,
                      isExpanded: true,
                      underline: Divider(color: Chalk.dim),
                      style: TextStyle(
                        fontFamily: Fonts.condensed,
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: Chalk.white,
                        fontFeatures: tabular,
                      ),
                      items: [
                        for (final f in Formation.values)
                          DropdownMenuItem(value: f, child: Text(f.label)),
                      ],
                      onChanged: (f) {
                        if (f != null) onOopFormation(f);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                key: const Key('tactics_reset_oop_btn'),
                onPressed: onResetMapping,
                icon: const Icon(Icons.refresh, size: 16),
                label: Text(tr('tactics.resetOopMapping')),
              ),
            ],
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              tr('tactics.oopSyncedHint', {'formation': ipFormation.label}),
              style: TextStyle(color: Chalk.dim, fontSize: 13),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(tr('tactics.onBallLost'), style: label),
        const SizedBox(height: 6),
        SegmentedButton<OopTransition>(
          segments: [
            for (final t in OopTransition.values)
              ButtonSegment(value: t, label: Text(t.label)),
          ],
          selected: {transition},
          onSelectionChanged: (s) => onTransition(s.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 4),
        Text(
          transition.description,
          style: TextStyle(color: Chalk.dim, fontSize: 12),
        ),
      ],
    );
  }
}

/// Lapangan 2D dengan animasi pergeseran halus (280 ms) untuk 11 pemain saat
/// berpindah tab IP ↔ OOP atau mengganti formasi, plus deteksi ketukan dot.
class _AnimatedTacticsPitch extends StatefulWidget {
  const _AnimatedTacticsPitch({required this.dots, required this.onTapDot});

  final List<PitchDot> dots;
  final ValueChanged<int> onTapDot;

  @override
  State<_AnimatedTacticsPitch> createState() => _AnimatedTacticsPitchState();
}

class _AnimatedTacticsPitchState extends State<_AnimatedTacticsPitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;
  late List<PitchDot> _from;
  late List<PitchDot> _to;

  @override
  void initState() {
    super.initState();
    _from = widget.dots;
    _to = widget.dots;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 1.0,
    );
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic);
  }

  @override
  void didUpdateWidget(covariant _AnimatedTacticsPitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    final moved = _positionsChanged(_to, widget.dots);
    if (moved) {
      _from = _currentDots(_curve.value);
      _to = widget.dots;
      _controller
        ..reset()
        ..forward();
    } else {
      // Hanya warna/label/indikator yang berubah: perbarui langsung tanpa animasi ulang.
      _from = widget.dots;
      _to = widget.dots;
    }
  }

  static bool _positionsChanged(List<PitchDot> a, List<PitchDot> b) {
    if (a.length != b.length) return true;
    for (var i = 0; i < a.length; i++) {
      if ((a[i].x - b[i].x).abs() > 1e-4 || (a[i].y - b[i].y).abs() > 1e-4) {
        return true;
      }
    }
    return false;
  }

  List<PitchDot> _currentDots(double t) {
    if (_from.length != _to.length || t >= 1.0) return _to;
    return [
      for (var i = 0; i < _to.length; i++)
        PitchDot(
          x: lerpDouble(_from[i].x, _to[i].x, t)!,
          y: lerpDouble(_from[i].y, _to[i].y, t)!,
          fill: _to[i].fill,
          stroke: _to[i].stroke,
          label: _to[i].label,
          name: _to[i].name,
          indicator: _to[i].indicator,
        ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: AspectRatio(
        aspectRatio: 105 / 68,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) {
                final current = _currentDots(_curve.value);
                final hit = Pitch2DPainter.hitTestDot(
                  details.localPosition,
                  size,
                  current,
                );
                if (hit != null) widget.onTapDot(hit);
              },
              child: AnimatedBuilder(
                animation: _curve,
                builder:
                    (context, _) => CustomPaint(
                      painter: Pitch2DPainter(
                        dots: _currentDots(_curve.value),
                      ),
                    ),
              ),
            );
          },
        ),
      ),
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
