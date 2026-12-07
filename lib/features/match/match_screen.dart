import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/game_actions.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/club_badge.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../core/widgets/nation_flag.dart';
import '../../data/services/game_engine.dart';
import '../../domain/enums/tactics.dart';
import '../../domain/match/match_engine_2d.dart';
import '../../domain/match/match_rules.dart';
import '../../domain/models/game_models.dart';
import '../../domain/models/match_models.dart';
import '../../l10n/l10n.dart';
import 'match_tactics_sheet.dart';
import 'pitch_2d_painter.dart';
import 'pitch_animator.dart';

enum _MatchLowerTab { commentary, stats }

/// Laga tim kita secara live di lapangan 2D. Kecepatan maksimal 2x.
class MatchScreen extends ConsumerStatefulWidget {
  const MatchScreen({super.key});

  @override
  ConsumerState<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends ConsumerState<MatchScreen>
    with SingleTickerProviderStateMixin {
  /// Ticker setiap frame: menggerakkan [PitchAnimator] dengan waktu nyata.
  /// Simulasi (per menit) tetap di engine; ticker hanya menghaluskan tampilan.
  late final Ticker _ticker = createTicker(_onTick);
  final PitchAnimator _animator = PitchAnimator();
  Duration _lastTick = Duration.zero;

  /// Jam permainan dalam satuan tick simulasi (6 tick = 1 menit permainan).
  /// Pada 1x satu menit permainan berlalu per detik nyata.
  static const double _ticksPerSecond = 6;
  static const double _maxFrameSeconds = 0.1;
  double _clock = 0;
  TickFrame? _tickFrame;
  int _shownMinute = 0;

  /// Banner peristiwa penting (offside, penalti, VAR, GLT, kartu merah).
  String? _bannerText;
  int _bannerTick = -100;

  MatchSession? _session;
  MatchSetup? _setup;
  Map<int, Player> _players = {};
  String? _error;
  bool _playing = false;
  bool _ourHome = true;
  int _speed = 1;
  bool _committed = false;
  bool _saving = false;
  _MatchLowerTab _lowerTab = _MatchLowerTab.commentary;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _animator.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final engine = ref.read(gameEngineProvider);
      final setup = await engine.prepareMatch();
      final state = await ref.read(gameStateProvider.future);
      final players = <int, Player>{
        for (final p in [...setup.home.starters, ...setup.home.bench]) p.id: p,
        for (final p in [...setup.away.starters, ...setup.away.bench]) p.id: p,
      };
      if (!mounted) return;
      setState(() {
        _setup = setup;
        _players = players;
        _ourHome = setup.fixture.homeClubId == state?.clubId;
        _session = MatchSession(
          seed: setup.seed,
          fixtureId: setup.fixture.id,
          home: setup.home,
          away: setup.away,
        );
      });
      final session = _session!;
      _animator.snap(
        session.currentDots(),
        ballX: session.ballX,
        ballY: session.ballY,
        carrier: session.carrierIndex,
      );
      _lastTick = Duration.zero;
      _ticker.start();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  // --- Pemutaran -------------------------------------------------------------

  /// Dipanggil setiap frame. Saat bola sudah sampai ujung lintasan menit ini
  /// dan permainan berjalan, engine maju satu menit.
  void _onTick(Duration elapsed) {
    final dt = math.min(
      (elapsed - _lastTick).inMicroseconds / 1e6,
      _maxFrameSeconds,
    );
    _lastTick = elapsed;
    final session = _session;
    if (session == null) return;

    // Jam permainan berjalan sendiri dengan waktu nyata × kecepatan. Tick
    // simulasi diambil dari jam, sehingga logika tidak bergantung pada
    // frame rate maupun pada animasi.
    if (_playing) _clock += dt * _speed * _ticksPerSecond;

    // Tick ke-k mengisi rentang jam [k-1, k). Jam tepat di batas tick cukup
    // dengan tick sebelumnya, sehingga simulasi tidak berjalan saat jeda.
    final needed = _clock.ceil();
    while (session.tick < needed && !session.finished) {
      final frame = session.stepTick();
      _tickFrame = frame;
      _animator.setTick(
        from: frame.from,
        to: frame.to,
        path: frame.ballPath,
        carrier: frame.carrierIndex,
        tickStart: (frame.tick - 1).toDouble(),
        offsideX: frame.offsideX,
      );
      _noteBanner(frame.events, session.tick);
    }

    // Jeda babak: berhenti tepat di akhir babak pertama.
    if (session.isHalfTimeBreak && _playing) {
      _playing = false;
      _clock = session.tick.toDouble();
    }
    if (session.finished && _playing) _playing = false;

    if (_tickFrame != null) _animator.update(_clock);

    // Komentar, menit, dan statistik cukup diperbarui sekali per menit.
    if (session.minute != _shownMinute) {
      _shownMinute = session.minute;
      setState(() {});
    }
  }

  void _togglePlay() {
    final session = _session;
    if (session == null || session.finished) return;
    setState(() => _playing = !_playing);
  }

  void _skipToEnd() {
    final session = _session;
    if (session == null) return;
    setState(() => _playing = false);
    while (!session.finished) {
      session.stepTick();
    }
    _clock = session.tick.toDouble();
    _tickFrame = null;
    _animator.snap(
      session.currentDots(),
      ballX: session.ballX,
      ballY: session.ballY,
      carrier: session.carrierIndex,
    );
    setState(() => _shownMinute = session.minute);
  }

  void _setSpeed(int speed) => setState(() => _speed = speed);

  // --- Intervensi ------------------------------------------------------------

  void _setMentality(Mentality m) {
    final session = _session;
    if (session == null) return;
    session.setMentality(_ourHome, m);
    setState(() {});
  }

  Future<void> _openTactics(Club? ourClub) async {
    final session = _session;
    if (session == null || session.finished) return;
    final wasPlaying = _playing;
    setState(() => _playing = false);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder:
          (ctx) => MatchTacticsSheet(
            session: session,
            isHome: _ourHome,
            club: ourClub,
            onChanged: () {
              if (mounted) setState(() {});
            },
          ),
    );
    if (!mounted) return;
    setState(() => _playing = wasPlaying && !session.finished);
  }

  /// Mengembalikan pesan kesalahan bila pergantian ditolak.
  String? _substitute(int outId, int inId) {
    final session = _session;
    if (session == null) return tr('match.notReady');
    try {
      session.substitute(_ourHome, outId, inId);
    } on StateError catch (e) {
      return e.message;
    }
    _animator.retarget(session.currentDots(), carrier: session.carrierIndex);
    setState(() {});
    return null;
  }

  /// Menyimpan banner untuk peristiwa penting (offside, penalti, VAR, dll.).
  void _noteBanner(List<MatchEvent> events, int tick) {
    const banners = {
      MatchEventType.offside,
      MatchEventType.penalty,
      MatchEventType.dive,
      MatchEventType.varReview,
      MatchEventType.varResult,
      MatchEventType.goalLineTech,
      MatchEventType.red,
    };
    for (final e in events) {
      if (banners.contains(e.type)) {
        _bannerText = e.text;
        _bannerTick = tick;
      }
    }
  }

  Future<void> _openSubs() async {
    final session = _session;
    if (session == null || session.finished) return;
    try {
      session.openSubWindow(_ourHome);
    } on StateError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.message)));
      }
      return;
    }
    // Kesempatan pergantian adalah kesempatan berhenti: jam ditahan.
    final wasPlaying = _playing;
    setState(() => _playing = false);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder:
          (ctx) => _SubsSheet(
            onPitch: session.onPitch(_ourHome),
            bench: session.benchPlayers(_ourHome),
            subsLeft: session.subsLeft(_ourHome),
            onSubstitute: _substitute,
          ),
    );
    _resumeAfterSubs(wasPlaying);
  }

  void _resumeAfterSubs(bool wasPlaying) {
    _session?.closeSubWindow();
    if (!mounted) return;
    setState(() => _playing = wasPlaying && !(_session?.finished ?? true));
  }

  Future<void> _finish() async {
    final setup = _setup;
    final session = _session;
    if (setup == null || session == null || !session.finished) return;
    setState(() => _saving = true);
    try {
      final result = await GameActions.commitMatch(
        ref,
        session.result(fixtureId: setup.fixture.id),
      );
      if (!mounted) return;
      _committed = true;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr('match.saveFailed', {'error': '$e'}))),
        );
      }
    }
  }

  Future<bool> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(tr('match.leaveTitle')),
            content: Text(tr('match.leaveBody')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(tr('match.keepPlaying')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(tr('match.leave')),
              ),
            ],
          ),
    );
    return ok ?? false;
  }

  // --- Tampilan --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final clubs = ref.watch(allClubsMapProvider).valueOrNull ?? const {};
    final session = _session;
    final setup = _setup;

    final canLeave = _committed || session == null || session.minute == 0;

    return PopScope(
      canPop: canLeave,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmLeave()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('match.title')),
          actions: [
            if (session != null && !session.finished)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton.icon(
                  onPressed:
                      () => _openTactics(
                        setup == null
                            ? null
                            : clubs[_ourHome
                                ? setup.home.clubId
                                : setup.away.clubId],
                      ),
                  icon: const Icon(Icons.tune, size: 18),
                  label: Text(_tacticsShapeLabel(session)),
                ),
              ),
          ],
        ),
        body:
            _error != null
                ? Center(
                  child: Text(tr('match.loadFailed', {'error': '$_error'})),
                )
                : session == null || setup == null
                ? const Center(child: CircularProgressIndicator())
                : _body(context, session, setup, clubs),
      ),
    );
  }

  String _tacticsShapeLabel(MatchSession session) {
    final ip = session.ipFormation(_ourHome);
    final oop = session.oopFormation(_ourHome);
    return oop == null ? ip.label : '${ip.label}/${oop.label}';
  }

  Widget _body(
    BuildContext context,
    MatchSession session,
    MatchSetup setup,
    Map<String, Club> clubs,
  ) {
    final homeClub = clubs[setup.home.clubId];
    final awayClub = clubs[setup.away.clubId];
    final ourClub = _ourHome ? homeClub : awayClub;
    final homeColor =
        homeClub != null ? colorFromHex(homeClub.primaryColor) : Chalk.blue;
    final awayColor =
        awayClub != null ? colorFromHex(awayClub.primaryColor) : Chalk.red;
    final st = session.stats;
    final mentality = session.mentality(_ourHome);

    final String? overlayBanner =
        session.isHalfTimeBreak
            ? tr('match.halfTimeBanner')
            : (_bannerText != null && session.tick - _bannerTick <= 4)
            ? _bannerText
            : null;

    return Column(
      children: [
        // 1. Papan skor ringkas dengan lencana klub, jam laga, dan status taktik
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: _ScoreboardCard(
            homeName: setup.home.name,
            awayName: setup.away.name,
            homeClub: homeClub,
            awayClub: awayClub,
            ourHome: _ourHome,
            homeGoals: session.homeGoals,
            awayGoals: session.awayGoals,
            clockText:
                session.minute == 0
                    ? tr('match.notStarted')
                    : session.clockText,
            statusLabel:
                session.finished
                    ? tr('match.fullTimeShort')
                    : session.isHalfTimeBreak
                    ? tr('match.halfTimeShort')
                    : session.minute > 0
                    ? tr('match.live')
                    : null,
            playing: _playing,
          ),
        ),

        // 2. Lapangan 2D dengan banner overlay (tanpa menggeser layout)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Chalk.line),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: AspectRatio(
                aspectRatio: 105 / 68,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: LivePitchPainter(
                          animator: _animator,
                          toDot: (pose, hasBall) {
                            final d = pose.dot;
                            final club = d.isHome ? homeClub : awayClub;
                            return PitchDot(
                              x: pose.x,
                              y: pose.y,
                              fill:
                                  club != null
                                      ? colorFromHex(club.primaryColor)
                                      : (d.isHome ? Colors.blue : Colors.red),
                              stroke:
                                  club != null
                                      ? colorFromHex(club.secondaryColor)
                                      : Colors.white,
                              label: '${d.shirt}',
                              name:
                                  hasBall
                                      ? _players[d.playerId]?.lastName
                                      : null,
                            );
                          },
                        ),
                      ),
                    ),
                    if (overlayBanner != null)
                      Positioned(
                        top: 8,
                        left: 16,
                        right: 16,
                        child: Center(
                          child: _PitchOverlayBanner(
                            text: overlayBanner,
                            isHalfTime: session.isHalfTimeBreak,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // 3. Bar kontrol pemutaran + aksi manajer (Taktik IP/OOP & Pergantian)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              IconButton.filled(
                key: const Key('match_play_pause_btn'),
                tooltip: _playing ? tr('match.pause') : tr('match.play'),
                onPressed: session.finished ? null : _togglePlay,
                visualDensity: VisualDensity.compact,
                icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
              ),
              const SizedBox(width: 6),
              _SpeedToggle(
                speed: _speed,
                enabled: !session.finished,
                onChanged: _setSpeed,
              ),
              const SizedBox(width: 4),
              IconButton.outlined(
                tooltip: tr('match.skip'),
                onPressed: session.finished ? null : _skipToEnd,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.fast_forward, size: 18),
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                key: const Key('match_open_tactics_btn'),
                onPressed:
                    session.finished ? null : () => _openTactics(ourClub),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.tune, size: 16),
                label: Text(tr('match.tacticsButton')),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: tr('match.subsButton', {
                  'subs': session.subsUsed(_ourHome),
                  'maxSubs': MatchSession.maxSubs,
                  'windows': session.windowsUsed(_ourHome),
                  'maxWindows': MatchRules.maxSubWindows,
                }),
                child: OutlinedButton.icon(
                  key: const Key('match_open_subs_btn'),
                  onPressed: session.finished ? null : _openSubs,
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  icon: const Icon(Icons.swap_horiz, size: 16),
                  label: Text(
                    '${session.subsUsed(_ourHome)}/${MatchSession.maxSubs}',
                    style: scoreStyle(size: 14),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 4. Mentalitas cepat
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<Mentality>(
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              segments: [
                for (final m in Mentality.values)
                  ButtonSegment(value: m, label: Text(m.label)),
              ],
              selected: {mentality},
              onSelectionChanged:
                  session.finished ? null : (s) => _setMentality(s.first),
              showSelectedIcon: false,
            ),
          ),
        ),

        // 5. Indikator laga ringkas (Penguasaan bola + metrik kunci)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: _MatchIndicatorsBar(
            stats: st,
            homeColor: homeColor,
            awayColor: awayColor,
          ),
        ),

        // 6. Tab panel bawah: Komentar | Statistik
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_MatchLowerTab>(
              key: const Key('match_lower_tab_switcher'),
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              segments: [
                ButtonSegment(
                  value: _MatchLowerTab.commentary,
                  label: Text(tr('match.tabCommentary')),
                ),
                ButtonSegment(
                  value: _MatchLowerTab.stats,
                  label: Text(tr('match.tabStats')),
                ),
              ],
              selected: {_lowerTab},
              onSelectionChanged: (s) => setState(() => _lowerTab = s.first),
              showSelectedIcon: false,
            ),
          ),
        ),

        Divider(height: 1, color: Chalk.line),

        // 7. Isi panel bawah
        Expanded(
          child:
              _lowerTab == _MatchLowerTab.commentary
                  ? ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: session.events.length,
                    separatorBuilder:
                        (_, _) => Divider(
                          height: 1,
                          indent: 56,
                          color: Chalk.line.withValues(alpha: 0.4),
                        ),
                    itemBuilder: (context, i) {
                      final e = session.events[session.events.length - 1 - i];
                      return _EventTile(event: e);
                    },
                  )
                  : _FullStatsPanel(
                    stats: st,
                    homeName: setup.home.name,
                    awayName: setup.away.name,
                    homeColor: homeColor,
                    awayColor: awayColor,
                  ),
        ),

        if (session.finished)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _finish,
                  icon: const Icon(Icons.save),
                  label: Text(
                    _saving ? tr('match.saving') : tr('match.saveAndReturn'),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Papan skor ringkas di bagian atas layar laga.
class _ScoreboardCard extends StatelessWidget {
  const _ScoreboardCard({
    required this.homeName,
    required this.awayName,
    required this.homeClub,
    required this.awayClub,
    required this.ourHome,
    required this.homeGoals,
    required this.awayGoals,
    required this.clockText,
    required this.statusLabel,
    required this.playing,
  });

  final String homeName;
  final String awayName;
  final Club? homeClub;
  final Club? awayClub;
  final bool ourHome;
  final int homeGoals;
  final int awayGoals;
  final String clockText;
  final String? statusLabel;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Chalk.boardRaised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Chalk.line),
      ),
      child: Row(
        children: [
          if (homeClub != null) ...[
            ClubBadge(club: homeClub!, size: 30),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              homeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: ourHome ? FontWeight.w800 : FontWeight.w600,
                color: ourHome ? Chalk.white : Chalk.dim,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$homeGoals - $awayGoals',
                  style: scoreStyle(size: 28, color: Chalk.white),
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Chalk.boardDeep,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: Chalk.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (statusLabel != null) ...[
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color:
                                playing
                                    ? Chalk.green
                                    : (statusLabel == tr('match.halfTimeShort')
                                        ? Chalk.yellow
                                        : Chalk.dim),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel!,
                          style: TextStyle(
                            fontFamily: Fonts.condensed,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: playing ? Chalk.green : Chalk.yellow,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        clockText,
                        style: scoreStyle(size: 12, color: Chalk.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Text(
              awayName,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: !ourHome ? FontWeight.w800 : FontWeight.w600,
                color: !ourHome ? Chalk.white : Chalk.dim,
              ),
            ),
          ),
          if (awayClub != null) ...[
            const SizedBox(width: 8),
            ClubBadge(club: awayClub!, size: 30),
          ],
        ],
      ),
    );
  }
}

/// Banner peristiwa penting yang melayang di atas lapangan (tanpa menggeser layout).
class _PitchOverlayBanner extends StatelessWidget {
  const _PitchOverlayBanner({required this.text, required this.isHalfTime});

  final String text;
  final bool isHalfTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color:
            isHalfTime
                ? Chalk.boardDeep.withValues(alpha: 0.92)
                : Chalk.boardDeep.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: isHalfTime ? Chalk.yellow : Chalk.white.withValues(alpha: 0.6),
        ),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: isHalfTime ? Chalk.yellow : Chalk.white,
        ),
      ),
    );
  }
}

/// Tombol ringkas pemilih kecepatan 1x / 2x.
class _SpeedToggle extends StatelessWidget {
  const _SpeedToggle({
    required this.speed,
    required this.enabled,
    required this.onChanged,
  });

  final int speed;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: enabled ? () => onChanged(speed == 1 ? 2 : 1) : null,
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        minimumSize: const Size(44, 36),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      child: Text('${speed}x', style: scoreStyle(size: 15)),
    );
  }
}

/// Strip indikator laga ringkas: bilah penguasaan bola + 3 metrik kunci.
class _MatchIndicatorsBar extends StatelessWidget {
  const _MatchIndicatorsBar({
    required this.stats,
    required this.homeColor,
    required this.awayColor,
  });

  final MatchStats stats;
  final Color homeColor;
  final Color awayColor;

  @override
  Widget build(BuildContext context) {
    final homePct = stats.homePossession.clamp(0, 100);
    final awayPct = stats.awayPossession.clamp(0, 100);
    final homeCards = stats.home.yellow + stats.home.red;
    final awayCards = stats.away.yellow + stats.away.red;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        color: Chalk.boardRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Chalk.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '$homePct%',
                style: scoreStyle(size: 14, color: Chalk.white),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      tr('match.possession'),
                      style: TextStyle(color: Chalk.dim, fontSize: 10),
                    ),
                    const SizedBox(height: 3),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: SizedBox(
                        height: 6,
                        child: Row(
                          children: [
                            Expanded(
                              flex: math.max(1, homePct),
                              child: Container(color: homeColor),
                            ),
                            Container(width: 2, color: Chalk.boardDeep),
                            Expanded(
                              flex: math.max(1, awayPct),
                              child: Container(color: awayColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$awayPct%',
                style: scoreStyle(size: 14, color: Chalk.white),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _MiniIndicator(
                label: tr('match.shots'),
                home: stats.home.shots,
                away: stats.away.shots,
              ),
              _MiniIndicator(
                label: tr('match.onTarget'),
                home: stats.home.onTarget,
                away: stats.away.onTarget,
              ),
              _MiniIndicator(
                label: tr('match.saves'),
                home: stats.home.saves,
                away: stats.away.saves,
              ),
              _MiniIndicator(
                label: tr('match.cards'),
                home: homeCards,
                away: awayCards,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniIndicator extends StatelessWidget {
  const _MiniIndicator({
    required this.label,
    required this.home,
    required this.away,
  });

  final String label;
  final int home;
  final int away;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$home - $away',
            style: scoreStyle(size: 14, color: Chalk.white),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: Chalk.dim, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

/// Panel statistik lengkap head-to-head pada tab Statistik.
class _FullStatsPanel extends StatelessWidget {
  const _FullStatsPanel({
    required this.stats,
    required this.homeName,
    required this.awayName,
    required this.homeColor,
    required this.awayColor,
  });

  final MatchStats stats;
  final String homeName;
  final String awayName;
  final Color homeColor;
  final Color awayColor;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('match_full_stats_list'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                homeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Chalk.dim,
                ),
              ),
            ),
            Expanded(
              child: Text(
                awayName,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Chalk.dim,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _StatCompareRow(
          label: tr('match.possession'),
          homeText: '${stats.homePossession}%',
          awayText: '${stats.awayPossession}%',
          homeValue: stats.homePossession,
          awayValue: stats.awayPossession,
          homeColor: homeColor,
          awayColor: awayColor,
        ),
        _StatCompareRow(
          label: tr('match.shots'),
          homeText: '${stats.home.shots}',
          awayText: '${stats.away.shots}',
          homeValue: stats.home.shots,
          awayValue: stats.away.shots,
          homeColor: homeColor,
          awayColor: awayColor,
        ),
        _StatCompareRow(
          label: tr('match.onTarget'),
          homeText: '${stats.home.onTarget}',
          awayText: '${stats.away.onTarget}',
          homeValue: stats.home.onTarget,
          awayValue: stats.away.onTarget,
          homeColor: homeColor,
          awayColor: awayColor,
        ),
        _StatCompareRow(
          label: tr('match.saves'),
          homeText: '${stats.home.saves}',
          awayText: '${stats.away.saves}',
          homeValue: stats.home.saves,
          awayValue: stats.away.saves,
          homeColor: homeColor,
          awayColor: awayColor,
        ),
        _StatCompareRow(
          label: tr('match.fouls'),
          homeText: '${stats.home.fouls}',
          awayText: '${stats.away.fouls}',
          homeValue: stats.home.fouls,
          awayValue: stats.away.fouls,
          homeColor: homeColor,
          awayColor: awayColor,
        ),
        _StatCompareRow(
          label: tr('match.yellowCards'),
          homeText: '${stats.home.yellow}',
          awayText: '${stats.away.yellow}',
          homeValue: stats.home.yellow,
          awayValue: stats.away.yellow,
          homeColor: Chalk.yellow,
          awayColor: Chalk.yellow,
        ),
        _StatCompareRow(
          label: tr('match.redCards'),
          homeText: '${stats.home.red}',
          awayText: '${stats.away.red}',
          homeValue: stats.home.red,
          awayValue: stats.away.red,
          homeColor: Chalk.red,
          awayColor: Chalk.red,
        ),
      ],
    );
  }
}

class _StatCompareRow extends StatelessWidget {
  const _StatCompareRow({
    required this.label,
    required this.homeText,
    required this.awayText,
    required this.homeValue,
    required this.awayValue,
    required this.homeColor,
    required this.awayColor,
  });

  final String label;
  final String homeText;
  final String awayText;
  final int homeValue;
  final int awayValue;
  final Color homeColor;
  final Color awayColor;

  @override
  Widget build(BuildContext context) {
    final total = homeValue + awayValue;
    final homeFlex = total == 0 ? 1 : math.max(1, (homeValue * 100 ~/ total));
    final awayFlex = total == 0 ? 1 : math.max(1, (awayValue * 100 ~/ total));

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 44,
                child: Text(
                  homeText,
                  style: scoreStyle(size: 16, color: Chalk.white),
                ),
              ),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Chalk.dim, fontSize: 12),
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  awayText,
                  textAlign: TextAlign.right,
                  style: scoreStyle(size: 16, color: Chalk.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 5,
              child:
                  total == 0
                      ? Container(color: Chalk.line)
                      : Row(
                        children: [
                          if (homeValue > 0)
                            Expanded(
                              flex: homeFlex,
                              child: Container(color: homeColor),
                            ),
                          if (homeValue > 0 && awayValue > 0)
                            Container(width: 2, color: Chalk.boardDeep),
                          if (awayValue > 0)
                            Expanded(
                              flex: awayFlex,
                              child: Container(color: awayColor),
                            ),
                        ],
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event});

  final MatchEvent event;

  @override
  Widget build(BuildContext context) {
    final style = switch (event.type) {
      MatchEventType.goal => TextStyle(
        fontWeight: FontWeight.w800,
        color: Chalk.yellow,
        fontSize: 13,
      ),
      MatchEventType.red => TextStyle(
        fontWeight: FontWeight.w700,
        color: Chalk.red,
        fontSize: 13,
      ),
      MatchEventType.yellow => TextStyle(color: Chalk.yellow, fontSize: 13),
      MatchEventType.mentality => TextStyle(color: Chalk.blue, fontSize: 13),
      _ => TextStyle(color: Chalk.white, fontSize: 13),
    };
    final icon = switch (event.type) {
      MatchEventType.goal => Icons.sports_soccer,
      MatchEventType.yellow => Icons.square,
      MatchEventType.red => Icons.square,
      MatchEventType.substitution => Icons.swap_horiz,
      MatchEventType.halfTime || MatchEventType.fullTime => Icons.flag,
      MatchEventType.save => Icons.back_hand,
      MatchEventType.shotOff || MatchEventType.chance => Icons.gps_fixed,
      MatchEventType.mentality => Icons.tune,
      _ => Icons.circle_outlined,
    };
    final iconColor = switch (event.type) {
      MatchEventType.goal => Chalk.yellow,
      MatchEventType.red => Colors.red,
      MatchEventType.yellow => Colors.amber,
      MatchEventType.mentality => Chalk.blue,
      MatchEventType.substitution => Chalk.green,
      _ => Chalk.dim,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 38,
            child: Text(
              event.label,
              style: scoreStyle(size: 14, color: Chalk.dim),
            ),
          ),
          Expanded(child: Text(event.text, style: style)),
          const SizedBox(width: 8),
          Icon(icon, size: 16, color: iconColor),
        ],
      ),
    );
  }
}

class _SubsSheet extends StatefulWidget {
  const _SubsSheet({
    required this.onPitch,
    required this.bench,
    required this.subsLeft,
    required this.onSubstitute,
  });

  final List<Player> onPitch;
  final List<Player> bench;
  final int subsLeft;
  final String? Function(int outId, int inId) onSubstitute;

  @override
  State<_SubsSheet> createState() => _SubsSheetState();
}

class _SubsSheetState extends State<_SubsSheet> {
  int? _out;
  int? _in;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                tr('match.subsLeft', {'n': widget.subsLeft}),
                style: theme.textTheme.titleMedium,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    Text(tr('match.subOut'), style: theme.textTheme.labelLarge),
                    for (final p in widget.onPitch)
                      RadioListTile<int>(
                        dense: true,
                        value: p.id,
                        groupValue: _out,
                        title: Row(
                          children: [
                            NationFlag(p.nationality, height: 11),
                            const SizedBox(width: 6),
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
                          '${p.position.label} · CA ${p.currentAbility}',
                        ),
                        onChanged: (v) => setState(() => _out = v),
                      ),
                    const SizedBox(height: 8),
                    Text(tr('match.subIn'), style: theme.textTheme.labelLarge),
                    for (final p in widget.bench)
                      RadioListTile<int>(
                        dense: true,
                        value: p.id,
                        groupValue: _in,
                        title: Row(
                          children: [
                            NationFlag(p.nationality, height: 11),
                            const SizedBox(width: 6),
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
                          '${p.position.label} · CA ${p.currentAbility}',
                        ),
                        onChanged: (v) => setState(() => _in = v),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed:
                    widget.subsLeft <= 0 || _out == null || _in == null
                        ? null
                        : () {
                          final err = widget.onSubstitute(_out!, _in!);
                          if (err != null) {
                            setState(() => _error = err);
                          } else if (context.mounted) {
                            Navigator.pop(context);
                          }
                        },
                child: Text(tr('match.substitute')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
