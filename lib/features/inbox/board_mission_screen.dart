import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_actions.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/models/season_models.dart';
import '../../domain/season/board_mission.dart';
import '../../domain/season/club_brief.dart';
import '../../l10n/l10n.dart';
import '../new_career/club_brief_sections.dart';

String _goalText(String key, int? n) => tr(key, {'n': n ?? 0});

/// Pesan sambutan dewan sebagai halaman penuh: visi klub, misi musim ini, dan
/// negosiasi target tiap misi (satu kali per misi) sebelum disepakati.
class BoardMissionScreen extends ConsumerWidget {
  const BoardMissionScreen({super.key, required this.messageId});

  final int messageId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messages = ref.watch(inboxProvider).valueOrNull;
    final m = messages?.where((e) => e.id == messageId).firstOrNull;
    final ours = ref.watch(ourClubProvider);
    final leagues = ref.watch(leaguesProvider).valueOrNull;
    final league = leagues?.where((l) => l.id == ours?.leagueId).firstOrNull;
    final leagueClubs =
        ours == null
            ? null
            : ref.watch(leagueClubsProvider(ours.leagueId)).valueOrNull;

    if (m == null || ours == null || league == null || leagueClubs == null) {
      return Scaffold(
        appBar: AppBar(title: Text(tr('board.title'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final brief = ClubBrief.of(ours, league, leagueClubs);
    final mission = BoardMission.parse(m.payload);
    final agreed = m.resolved;

    GoalView view(int i, ClubGoal g) {
      if (mission == null) return (title: null, oldTitle: null, action: null);
      final won = mission.wonOption(i);
      if (won != null && won < g.options.length) {
        final o = g.options[won];
        return (
          title: _goalText(o.key, o.n),
          oldTitle: _goalText(g.key, g.n),
          action: _StatusPill(tr('board.won'), ok: true),
        );
      }
      if (mission.isLost(i)) {
        return (
          title: null,
          oldTitle: null,
          action: _StatusPill(tr('board.lost'), ok: false),
        );
      }
      if (agreed || g.options.isEmpty) {
        return (title: null, oldTitle: null, action: null);
      }
      return (
        title: null,
        oldTitle: null,
        action: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap:
              () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder:
                      (_) => BoardNegotiationScreen(
                        message: m,
                        goalIndex: i,
                        goal: g,
                      ),
                ),
              ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: Chalk.white),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              tr('board.negotiate'),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(tr('board.title'))),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: m.category.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: inboxBoardColor,
                        ),
                      ),
                      TextSpan(text: ', ${formatDate(m.date)}'),
                    ],
                  ),
                  style: TextStyle(fontSize: 14, color: Chalk.dim),
                ),
                const SizedBox(height: 8),
                Text(
                  trText(m.title),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  trText(m.body),
                  style: TextStyle(fontSize: 14, height: 1.5, color: Chalk.dim),
                ),
                if (!agreed) ...[
                  const SizedBox(height: 14),
                  Text(
                    tr('board.hint'),
                    style: TextStyle(fontSize: 14, height: 1.5, color: Chalk.dim),
                  ),
                ],
              ],
            ),
          ),
          ClubBriefSections(
            club: ours,
            brief: brief,
            showClubStats: false,
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
            missionNote: tr(agreed ? 'board.agreed' : 'board.oneEach'),
            goalView: view,
          ),
        ],
      ),
      bottomNavigationBar:
          agreed
              ? null
              : SafeArea(
                child: Container(
                  decoration: BoxDecoration(
                    color: Chalk.board,
                    border: Border(top: BorderSide(color: Chalk.line)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        await GameActions.resolve(ref, m, 'accept');
                        nav.pop();
                      },
                      child: Text(tr('board.accept')),
                    ),
                  ),
                ),
              ),
    );
  }
}

Color get inboxBoardColor => Chalk.pink;

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.text, {required this.ok});

  final String text;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final color = ok ? Chalk.green : Chalk.yellow;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

enum _Phase { pick, wait, result }

/// Negosiasi satu misi: pilih target lebih rendah → dewan berunding → hasil.
class BoardNegotiationScreen extends ConsumerStatefulWidget {
  const BoardNegotiationScreen({
    super.key,
    required this.message,
    required this.goalIndex,
    required this.goal,
  });

  final InboxMessage message;
  final int goalIndex;
  final ClubGoal goal;

  @override
  ConsumerState<BoardNegotiationScreen> createState() =>
      _BoardNegotiationScreenState();
}

class _BoardNegotiationScreenState
    extends ConsumerState<BoardNegotiationScreen> {
  _Phase _phase = _Phase.pick;
  int _opt = 0;
  bool _won = false;

  ClubGoal get _g => widget.goal;
  String get _current => _goalText(_g.key, _g.n);
  String _optText(int i) => _goalText(_g.options[i].key, _g.options[i].n);

  Future<void> _submit() async {
    final chosen = _opt;
    setState(() => _phase = _Phase.wait);
    final started = DateTime.now();
    final won = await GameActions.call(
      ref,
      (e) => e.negotiateMission(
        widget.message,
        goal: widget.goalIndex,
        option: chosen,
        chance: _g.options[chosen].chance,
      ),
    );
    // Beri jeda singkat agar terasa dewan sedang berunding.
    final left = 1100 - DateTime.now().difference(started).inMilliseconds;
    if (left > 0) await Future<void>.delayed(Duration(milliseconds: left));
    if (!mounted) return;
    setState(() {
      _won = won;
      _phase = _Phase.result;
    });
  }

  String get _tag =>
      _g.main
          ? tr('brief.main')
          : _g.key == 'brief.goal.wages'
          ? tr('brief.finance')
          : tr('brief.bonus');

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _Phase.pick => _pick(),
      _Phase.wait => _wait(),
      _Phase.result => _result(),
    };
  }

  Widget _footer(String label, VoidCallback onTap, {VoidCallback? onCancel}) {
    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: Chalk.board,
          border: Border(top: BorderSide(color: Chalk.line)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Row(
          children: [
            if (onCancel != null) ...[
              Expanded(
                flex: 6,
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: onCancel,
                    child: Text(tr('common.cancel')),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 10,
              child: SizedBox(
                height: 48,
                child: FilledButton(onPressed: onTap, child: Text(label)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String t) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 14),
    child: Text(
      t,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Chalk.dim,
      ),
    ),
  );

  Widget _pick() {
    return Scaffold(
      appBar: AppBar(title: Text(tr('board.negoTitle'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        children: [
          _heading(tr('board.current')),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: Chalk.boardRaised,
              border: Border.all(color: Chalk.line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_tag, style: TextStyle(fontSize: 12.5, color: Chalk.dim)),
                Text(
                  _current,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _heading(tr('board.askLower')),
          for (var i = 0; i < _g.options.length; i++) _option(i),
          const SizedBox(height: 6),
          Text(
            tr('board.note'),
            style: TextStyle(fontSize: 14, height: 1.5, color: Chalk.dim),
          ),
        ],
      ),
      bottomNavigationBar: _footer(tr('board.submit'), _submit),
    );
  }

  Widget _option(int i) {
    final on = i == _opt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _opt = i),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: on ? Chalk.boardRaised : null,
            border: Border.all(color: on ? Chalk.white : Chalk.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: on ? Chalk.white : Chalk.dim,
                    width: on ? 5 : 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _optText(i),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tr(i == 0 ? 'board.easeSmall' : 'board.easeBig'),
                      style: TextStyle(fontSize: 12.5, color: Chalk.dim),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: Chalk.boardRaised,
                  border: Border.all(color: Chalk.line),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  tr('board.chance', {'n': _g.options[i].chance}),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _wait() {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(tr('board.negoTitle')),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 18),
            Text(
              tr('board.waiting'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              tr('board.proposing', {'goal': _optText(_opt)}),
              style: TextStyle(fontSize: 14, color: Chalk.dim),
            ),
          ],
        ),
      ),
    );
  }

  Widget _result() {
    final color = _won ? Chalk.green : Chalk.yellow;
    Widget row(String label, String value, {bool strong = false}) => Container(
      width: double.infinity,
      color: strong ? Chalk.boardRaised : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12.5, color: Chalk.dim)),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(tr('board.resultTitle')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.15),
              ),
              child: Text(
                _won ? '✓' : '✕',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            tr(_won ? 'board.success' : 'board.fail'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: Fonts.condensed,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            tr(_won ? 'board.successBody' : 'board.failBody'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.5, color: Chalk.dim),
          ),
          const SizedBox(height: 32),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              border: Border.all(color: Chalk.line),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                row(tr(_won ? 'board.prevTarget' : 'board.mission'), _current),
                Divider(height: 1, color: Chalk.line),
                row(
                  tr(_won ? 'board.newTarget' : 'board.target'),
                  _won ? _optText(_opt) : tr('board.unchanged'),
                  strong: true,
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _footer(
        tr('board.back'),
        () => Navigator.of(context).pop(),
      ),
    );
  }
}
