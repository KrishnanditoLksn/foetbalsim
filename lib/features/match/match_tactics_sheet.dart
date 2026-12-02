import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../core/widgets/nation_flag.dart';
import '../../domain/enums/tactics.dart';
import '../../domain/match/match_engine_2d.dart';
import '../../domain/models/game_models.dart';
import '../../l10n/l10n.dart';
import '../tactics/tactics_screen.dart' show TacticsPhase;
import 'pitch_2d_painter.dart';

/// Bottom sheet pengaturan taktik dua fase (In Possession & Out of Possession)
/// secara langsung selama pertandingan berlangsung.
class MatchTacticsSheet extends StatefulWidget {
  const MatchTacticsSheet({
    super.key,
    required this.session,
    required this.isHome,
    required this.club,
    required this.onChanged,
  });

  final MatchSession session;
  final bool isHome;
  final Club? club;
  final VoidCallback onChanged;

  @override
  State<MatchTacticsSheet> createState() => _MatchTacticsSheetState();
}

class _MatchTacticsSheetState extends State<MatchTacticsSheet> {
  TacticsPhase _phase = TacticsPhase.inPossession;
  int? _selectedSlot;

  MatchSession get _session => widget.session;
  bool get _isHome => widget.isHome;

  void _apply({
    Mentality? mentality,
    Formation? ipFormation,
    Formation? oopFormation,
    bool clearOopFormation = false,
    List<int>? oopSlotOrder,
    IpTransition? ipTransition,
    OopTransition? oopTransition,
    List<PlayerIpInstruction>? ipInstructions,
    List<PlayerOopInstruction>? oopInstructions,
  }) {
    _session.updateTactics(
      _isHome,
      mentality: mentality,
      ipFormation: ipFormation,
      oopFormation: oopFormation,
      clearOopFormation: clearOopFormation,
      oopSlotOrder: oopSlotOrder,
      ipTransition: ipTransition,
      oopTransition: oopTransition,
      ipInstructions: ipInstructions,
      oopInstructions: oopInstructions,
    );
    widget.onChanged();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ipFormation = _session.ipFormation(_isHome);
    final oopFormation = _session.oopFormation(_isHome);
    final effectiveOop = _session.effectiveOopFormation(_isHome);
    final oopSlotOrder = _session.oopSlotOrder(_isHome);
    final mentality = _session.mentality(_isHome);
    final ipTransition = _session.ipTransition(_isHome);
    final oopTransition = _session.oopTransition(_isHome);
    final ipInstructions = _session.ipInstructions(_isHome);
    final oopInstructions = _session.oopInstructions(_isHome);
    final lineup = _session.lineupSlots(_isHome);

    final isIp = _phase == TacticsPhase.inPossession;
    final hasSeparateOop = oopFormation != null;
    final shapeSummary =
        hasSeparateOop
            ? '${ipFormation.label} / ${oopFormation.label}'
            : ipFormation.label;

    final dots = _buildPitchDots(
      lineup: lineup,
      ipFormation: ipFormation,
      effectiveOop: effectiveOop,
      oopSlotOrder: oopSlotOrder,
      ipInstructions: ipInstructions,
      oopInstructions: oopInstructions,
    );

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.88,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('match.tacticsTitle'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$shapeSummary · ${mentality.label}',
                          style: TextStyle(
                            fontFamily: Fonts.condensed,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Chalk.yellow,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    key: const Key('match_tactics_done_btn'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(tr('match.done')),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Chalk.line),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  Text(
                    tr('tactics.mentality'),
                    style: TextStyle(color: Chalk.dim, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  SegmentedButton<Mentality>(
                    segments: [
                      for (final m in Mentality.values)
                        ButtonSegment(value: m, label: Text(m.label)),
                    ],
                    selected: {mentality},
                    onSelectionChanged: (s) => _apply(mentality: s.first),
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<TacticsPhase>(
                    key: const Key('match_tactics_phase_switcher'),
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
                        _selectedSlot = null;
                      });
                    },
                    showSelectedIcon: false,
                  ),
                  const SizedBox(height: 12),
                  if (isIp)
                    _buildIpControls(ipFormation, ipTransition)
                  else
                    _buildOopControls(
                      ipFormation,
                      oopFormation,
                      oopTransition,
                      oopInstructions,
                    ),
                  const SizedBox(height: 12),
                  _LiveTacticsPitch(
                    dots: dots,
                    onTapDot: (idx) {
                      if (idx < 0 || idx >= lineup.length) return;
                      if (!lineup[idx].active) return;
                      _openInstructionSheet(
                        slotIndex: idx,
                        player: lineup[idx].player,
                        ipFormation: ipFormation,
                        oopFormation: oopFormation,
                        oopSlotOrder: oopSlotOrder,
                        ipInstructions: ipInstructions,
                        oopInstructions: oopInstructions,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _buildSwapHint(lineup, isIp, hasSeparateOop),
                  const SizedBox(height: 10),
                  SectionHeader(tr('tactics.startingXI')),
                  for (var i = 0; i < lineup.length; i++)
                    _buildPlayerRow(
                      slotIndex: i,
                      entry: lineup[i],
                      ipFormation: ipFormation,
                      oopFormation: oopFormation,
                      effectiveOop: effectiveOop,
                      oopSlotOrder: oopSlotOrder,
                      ipInstructions: ipInstructions,
                      oopInstructions: oopInstructions,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIpControls(Formation ipFormation, IpTransition ipTransition) {
    final label = TextStyle(color: Chalk.dim, fontSize: 12);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('tactics.ipFormation'), style: label),
        DropdownButton<Formation>(
          key: const Key('match_tactics_ip_formation'),
          value: ipFormation,
          isExpanded: true,
          underline: Divider(color: Chalk.dim),
          style: TextStyle(
            fontFamily: Fonts.condensed,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: Chalk.white,
            fontFeatures: tabular,
          ),
          items: [
            for (final f in Formation.values)
              DropdownMenuItem(value: f, child: Text(f.label)),
          ],
          onChanged: (f) {
            if (f != null) _apply(ipFormation: f);
          },
        ),
        const SizedBox(height: 8),
        Text(tr('tactics.onBallWon'), style: label),
        const SizedBox(height: 6),
        SegmentedButton<IpTransition>(
          key: const Key('match_tactics_ip_transition'),
          segments: [
            for (final t in IpTransition.values)
              ButtonSegment(value: t, label: Text(t.label)),
          ],
          selected: {ipTransition},
          onSelectionChanged: (s) => _apply(ipTransition: s.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 4),
        Text(
          ipTransition.description,
          style: TextStyle(color: Chalk.dim, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildOopControls(
    Formation ipFormation,
    Formation? oopFormation,
    OopTransition oopTransition,
    List<PlayerOopInstruction> oopInstructions,
  ) {
    final label = TextStyle(color: Chalk.dim, fontSize: 12);
    final isSeparate = oopFormation != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: const Key('match_tactics_separate_oop_switch'),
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
          onChanged: (enabled) {
            if (enabled) {
              final defaultOop =
                  ipFormation == Formation.f442
                      ? Formation.f451
                      : Formation.f442;
              _apply(oopFormation: defaultOop);
            } else {
              _apply(clearOopFormation: true);
            }
          },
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
                      key: const Key('match_tactics_oop_formation'),
                      value: oopFormation,
                      isExpanded: true,
                      underline: Divider(color: Chalk.dim),
                      style: TextStyle(
                        fontFamily: Fonts.condensed,
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Chalk.white,
                        fontFeatures: tabular,
                      ),
                      items: [
                        for (final f in Formation.values)
                          DropdownMenuItem(value: f, child: Text(f.label)),
                      ],
                      onChanged: (f) {
                        if (f != null) _apply(oopFormation: f);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                key: const Key('match_tactics_reset_oop_btn'),
                onPressed: () {
                  final newOrder = TacticsHelper.computeOopSlotOrder(
                    ipFormation,
                    oopFormation,
                  );
                  _apply(oopSlotOrder: newOrder);
                },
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
              style: TextStyle(color: Chalk.dim, fontSize: 12),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(tr('tactics.onBallLost'), style: label),
        const SizedBox(height: 6),
        SegmentedButton<OopTransition>(
          key: const Key('match_tactics_oop_transition'),
          segments: [
            for (final t in OopTransition.values)
              ButtonSegment(value: t, label: Text(t.label)),
          ],
          selected: {oopTransition},
          onSelectionChanged: (s) => _apply(oopTransition: s.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 4),
        Text(
          oopTransition.description,
          style: TextStyle(color: Chalk.dim, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildSwapHint(
    List<({Player player, int slotIndex, bool active})> lineup,
    bool isIp,
    bool hasSeparateOop,
  ) {
    if (_selectedSlot == null) {
      return Text(
        !isIp && hasSeparateOop
            ? tr('tactics.oopSwapHint')
            : tr('match.liveTacticsHint'),
        style: TextStyle(color: Chalk.dim, fontSize: 12),
      );
    }
    final selName = lineup[_selectedSlot!].player.fullName;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: Chalk.yellow.withValues(alpha: 0.14),
        border: Border(left: BorderSide(color: Chalk.yellow, width: 3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              tr('tactics.swapping', {'name': selName}),
              style: TextStyle(
                color: Chalk.yellow,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _selectedSlot = null),
            style: TextButton.styleFrom(foregroundColor: Chalk.yellow),
            child: Text(tr('common.cancel')),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerRow({
    required int slotIndex,
    required ({Player player, int slotIndex, bool active}) entry,
    required Formation ipFormation,
    required Formation? oopFormation,
    required Formation effectiveOop,
    required List<int> oopSlotOrder,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
  }) {
    final isIp = _phase == TacticsPhase.inPossession;
    final slot =
        isIp
            ? ipFormation.slots[slotIndex]
            : effectiveOop.slots[oopSlotOrder[slotIndex]];
    final isDefaultInstr =
        isIp
            ? ipInstructions[slotIndex] == PlayerIpInstruction.balanced
            : oopInstructions[slotIndex] == PlayerOopInstruction.balanced;
    final instrLabel =
        isIp
            ? ipInstructions[slotIndex].label
            : oopInstructions[slotIndex].label;
    final dist =
        oopFormation == null
            ? 0.0
            : TacticsHelper.transitionDistance(
              ipFormation,
              effectiveOop,
              slotIndex,
              oopSlotOrder[slotIndex],
            );
    final distLevel = TacticsHelper.classifyTransitionDistance(dist);
    final selected = _selectedSlot == slotIndex;

    void openSheet() {
      if (!entry.active) return;
      _openInstructionSheet(
        slotIndex: slotIndex,
        player: entry.player,
        ipFormation: ipFormation,
        oopFormation: oopFormation,
        oopSlotOrder: oopSlotOrder,
        ipInstructions: ipInstructions,
        oopInstructions: oopInstructions,
      );
    }

    return InkWell(
      key: Key('match_tactics_slot_$slotIndex'),
      onTap:
          !entry.active
              ? null
              : () => _tapSlot(
                slotIndex: slotIndex,
                oopFormation: oopFormation,
                oopSlotOrder: oopSlotOrder,
              ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color:
              selected
                  ? Chalk.yellow.withValues(alpha: 0.14)
                  : Colors.transparent,
          border: Border(
            bottom: BorderSide(color: Chalk.line.withValues(alpha: 0.5)),
            left:
                selected
                    ? BorderSide(color: Chalk.yellow, width: 3)
                    : BorderSide.none,
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 34,
              child: Text(
                slot.label,
                style: TextStyle(
                  fontFamily: Fonts.condensed,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: entry.active ? Chalk.white : Chalk.dim,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NationFlag(entry.player.nationality, height: 11),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          entry.player.fullName,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: entry.active ? Chalk.white : Chalk.dim,
                            decoration:
                                entry.active
                                    ? null
                                    : TextDecoration.lineThrough,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${entry.player.position.label} · ${entry.player.currentAbility}',
                        style: TextStyle(color: Chalk.dim, fontSize: 11),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!entry.active)
                        Text(
                          tr('match.sentOff'),
                          style: TextStyle(
                            color: Chalk.red,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else
                        GestureDetector(
                          onTap: openSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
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
                                color:
                                    isDefaultInstr ? Chalk.dim : Chalk.yellow,
                              ),
                            ),
                          ),
                        ),
                      if (entry.active &&
                          oopFormation != null &&
                          distLevel == TransitionDistanceLevel.extreme)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 13,
                              color: Colors.orangeAccent,
                            ),
                            const SizedBox(width: 2),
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
                ],
              ),
            ),
            if (entry.active)
              IconButton(
                key: Key('match_tactics_instr_btn_$slotIndex'),
                icon: Icon(
                  Icons.tune,
                  size: 18,
                  color: isDefaultInstr ? Chalk.dim : Chalk.yellow,
                ),
                tooltip: tr('tactics.instructionTooltip'),
                visualDensity: VisualDensity.compact,
                onPressed: openSheet,
              ),
          ],
        ),
      ),
    );
  }

  void _tapSlot({
    required int slotIndex,
    required Formation? oopFormation,
    required List<int> oopSlotOrder,
  }) {
    if (_selectedSlot == null) {
      setState(() => _selectedSlot = slotIndex);
      return;
    }
    if (_selectedSlot == slotIndex) {
      setState(() => _selectedSlot = null);
      return;
    }
    final a = _selectedSlot!;
    final isOopSeparate =
        _phase == TacticsPhase.outOfPossession && oopFormation != null;
    if (isOopSeparate) {
      if (a == 0 || slotIndex == 0) {
        setState(() => _selectedSlot = null);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('tactics.gkLockedOop'))));
        return;
      }
      final nextOrder = [...oopSlotOrder];
      final tmp = nextOrder[a];
      nextOrder[a] = nextOrder[slotIndex];
      nextOrder[slotIndex] = tmp;
      setState(() => _selectedSlot = null);
      _apply(oopSlotOrder: nextOrder);
      return;
    }
    setState(() => _selectedSlot = null);
    _session.swapPitchSlots(_isHome, a, slotIndex);
    widget.onChanged();
    setState(() {});
  }

  Future<void> _openInstructionSheet({
    required int slotIndex,
    required Player player,
    required Formation ipFormation,
    required Formation? oopFormation,
    required List<int> oopSlotOrder,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
  }) async {
    final effectiveOop = oopFormation ?? ipFormation;
    final ipSlot = ipFormation.slots[slotIndex];
    final oopSlot = effectiveOop.slots[oopSlotOrder[slotIndex]];
    final dist =
        oopFormation == null
            ? 0.0
            : TacticsHelper.transitionDistance(
              ipFormation,
              effectiveOop,
              slotIndex,
              oopSlotOrder[slotIndex],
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
          (ctx) => _MatchPlayerInstructionSheet(
            player: player,
            ipSlot: ipSlot,
            oopSlot: oopSlot,
            hasSeparateOop: oopFormation != null,
            distanceLevel: distLevel,
            initialIp: curIp[slotIndex],
            initialOop: curOop[slotIndex],
            onChanged: (newIp, newOop) {
              curIp = [...curIp]..[slotIndex] = newIp;
              curOop = [...curOop]..[slotIndex] = newOop;
              _apply(ipInstructions: curIp, oopInstructions: curOop);
            },
          ),
    );
  }

  List<PitchDot> _buildPitchDots({
    required List<({Player player, int slotIndex, bool active})> lineup,
    required Formation ipFormation,
    required Formation effectiveOop,
    required List<int> oopSlotOrder,
    required List<PlayerIpInstruction> ipInstructions,
    required List<PlayerOopInstruction> oopInstructions,
  }) {
    final isIp = _phase == TacticsPhase.inPossession;
    final club = widget.club;
    final fill = club != null ? colorFromHex(club.primaryColor) : Colors.blue;
    final baseStroke =
        club != null ? colorFromHex(club.secondaryColor) : Colors.white;

    return [
      for (var i = 0; i < lineup.length; i++)
        () {
          final entry = lineup[i];
          final slot =
              isIp
                  ? ipFormation.slots[i]
                  : effectiveOop.slots[oopSlotOrder[i]];
          var x = slot.depth;
          final y = slot.lateral;
          final PitchDotIndicator indicator;
          if (!entry.active) {
            indicator = PitchDotIndicator.none;
          } else if (isIp) {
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
          final name = entry.player.lastName;
          return PitchDot(
            x: x,
            y: y,
            fill: entry.active ? fill : Chalk.grey.withValues(alpha: 0.45),
            stroke:
                !entry.active
                    ? Chalk.red
                    : (_selectedSlot == i ? Chalk.yellow : baseStroke),
            label: entry.active ? '${i + 1}' : '×',
            name: name.length > 9 ? name.substring(0, 9) : name,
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
}

class _LiveTacticsPitch extends StatefulWidget {
  const _LiveTacticsPitch({required this.dots, required this.onTapDot});

  final List<PitchDot> dots;
  final ValueChanged<int> onTapDot;

  @override
  State<_LiveTacticsPitch> createState() => _LiveTacticsPitchState();
}

class _LiveTacticsPitchState extends State<_LiveTacticsPitch>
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
      duration: const Duration(milliseconds: 260),
      value: 1.0,
    );
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic);
  }

  @override
  void didUpdateWidget(covariant _LiveTacticsPitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_positionsChanged(_to, widget.dots)) {
      _from = _currentDots(_curve.value);
      _to = widget.dots;
      _controller
        ..reset()
        ..forward();
    } else {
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
      borderRadius: BorderRadius.circular(8),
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

class _MatchPlayerInstructionSheet extends StatefulWidget {
  const _MatchPlayerInstructionSheet({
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
  State<_MatchPlayerInstructionSheet> createState() =>
      _MatchPlayerInstructionSheetState();
}

class _MatchPlayerInstructionSheetState
    extends State<_MatchPlayerInstructionSheet> {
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
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        tr('tactics.slotMapping', {
                          'ip': widget.ipSlot.label,
                          'oop': widget.oopSlot.label,
                        }),
                        style: TextStyle(color: Chalk.dim, fontSize: 12),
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
            const SizedBox(height: 12),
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
                    key: Key('match_instr_ip_${opt.name}'),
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
            const SizedBox(height: 12),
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
                    key: Key('match_instr_oop_${opt.name}'),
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
