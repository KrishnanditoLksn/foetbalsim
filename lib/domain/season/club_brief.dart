import '../models/game_models.dart';
import 'league_table.dart';

/// Karakter klub di liganya; menentukan teks visi.
enum ClubAmbition { contender, upperMid, midTable, survival }

/// Target yang lebih rendah yang bisa diajukan saat negosiasi.
class ClubGoalOption {
  const ClubGoalOption(this.key, this.n, this.chance);

  final String key;
  final int? n;

  /// Peluang berhasil, dalam persen.
  final int chance;
}

/// Satu misi dewan. [key] kunci teks; [n] angka yang ditampilkan di teks.
class ClubGoal {
  const ClubGoal(this.key, {this.n, this.main = false, this.options = const []});

  /// Target lebih rendah untuk negosiasi (kosong = tidak bisa dinegosiasikan).
  final List<ClubGoalOption> options;

  final String key;
  final int? n;

  /// Misi utama (sama dengan target di pesan sambutan dewan).
  final bool main;
}

/// Ringkasan klub untuk dialog konfirmasi karier baru: visi dan misi dewan
/// yang diturunkan dari reputasi klub di ligannya. Target utama memakai
/// rumus yang sama dengan pesan sambutan dewan ([LeagueTable.targetPosition]).
class ClubBrief {
  const ClubBrief({
    required this.reputationRank,
    required this.teams,
    required this.ambition,
    required this.goals,
  });

  /// Peringkat reputasi klub di ligannya (1 = tertinggi).
  final int reputationRank;
  final int teams;
  final ClubAmbition ambition;
  final List<ClubGoal> goals;

  String get visionKey => 'brief.vision.${ambition.name}';

  static ClubBrief of(Club club, League league, List<Club> leagueClubs) {
    final teams = leagueClubs.length;
    final sorted = [...leagueClubs]
      ..sort((a, b) => b.reputation.compareTo(a.reputation));
    final rank = sorted.indexWhere((c) => c.id == club.id) + 1;
    final target = LeagueTable.targetPosition(club.reputation, teams);
    final dangerFrom = teams - league.slotDegradasi - 2;
    final canPromote = league.slotPromosi > 0;

    final ClubAmbition ambition;
    if (target <= (canPromote ? league.slotPromosi : 4)) {
      ambition = ClubAmbition.contender;
    } else if (target <= teams * 0.4) {
      ambition = ClubAmbition.upperMid;
    } else if (target > dangerFrom) {
      ambition = ClubAmbition.survival;
    } else {
      ambition = ClubAmbition.midTable;
    }

    // Dua opsi turun: peluang 60% dan 35%. Peringkat tidak boleh sampai juru
    // kunci.
    List<ClubGoalOption> lower(String key, int from, {int step = 1}) => [
      for (final (i, chance) in const [(1, 60), (2, 35)])
        if (from + i * step < teams)
          ClubGoalOption(key, from + i * step, chance),
    ];

    final goals = <ClubGoal>[
      ClubGoal(
        'brief.goal.position',
        n: target,
        main: true,
        options: lower('brief.goal.position', target),
      ),
    ];
    if (canPromote && ambition == ClubAmbition.contender) {
      goals.add(
        ClubGoal(
          'brief.goal.promotion',
          options: lower('brief.goal.position', league.slotPromosi),
        ),
      );
    } else if (!canPromote && target <= 4) {
      goals.add(
        ClubGoal(
          'brief.goal.europe',
          options: lower('brief.goal.position', 4),
        ),
      );
    } else if (ambition == ClubAmbition.survival) {
      goals.add(const ClubGoal('brief.goal.safe'));
    } else {
      final half = (teams / 2).ceil();
      goals.add(
        ClubGoal(
          'brief.goal.upperHalf',
          n: half,
          options: lower('brief.goal.upperHalf', half, step: 2),
        ),
      );
    }
    goals.add(
      const ClubGoal(
        'brief.goal.wages',
        options: [
          ClubGoalOption('brief.goal.wagesOver', 5, 60),
          ClubGoalOption('brief.goal.wagesOver', 10, 35),
        ],
      ),
    );

    return ClubBrief(
      reputationRank: rank,
      teams: teams,
      ambition: ambition,
      goals: goals,
    );
  }
}
