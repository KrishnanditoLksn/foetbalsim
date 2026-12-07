import '../enums/tactics.dart';

/// Susunan taktik sebuah klub yang disimpan di save (tabel ClubTactics).
/// [starterIds] berurutan sesuai slot formasi utama (In Possession);
/// [subIds] adalah bangku cadangan.
class ClubTactic {
  const ClubTactic({
    required this.clubId,
    required this.formation,
    required this.mentality,
    required this.starterIds,
    required this.subIds,
    this.outOfPossessionFormation,
    this.oopSlotOrder = TacticsHelper.identitySlotOrder,
    this.ipTransition = IpTransition.holdShape,
    this.oopTransition = OopTransition.regroup,
    this.ipInstructions = TacticsHelper.defaultIpInstructions,
    this.oopInstructions = TacticsHelper.defaultOopInstructions,
  });

  final String clubId;
  final Formation formation;
  final Mentality mentality;
  final List<int> starterIds;
  final List<int> subIds;

  /// Formasi opsional saat tidak menguasai bola; null = sinkron dengan [formation].
  final Formation? outOfPossessionFormation;

  /// Permutasi 11 indeks `0..10` (`oopSlotOrder[0] == 0`) yang memetakan
  /// `starterIds[i]` ke `effectiveOopFormation.slots[oopSlotOrder[i]]`.
  final List<int> oopSlotOrder;

  /// Transisi saat merebut bola (tab In Possession).
  final IpTransition ipTransition;

  /// Transisi saat kehilangan bola (tab Out of Possession).
  final OopTransition oopTransition;

  /// 11 instruksi In Possession berurutan sesuai `starterIds[0..10]`.
  final List<PlayerIpInstruction> ipInstructions;

  /// 11 instruksi Out of Possession berurutan sesuai `starterIds[0..10]`.
  final List<PlayerOopInstruction> oopInstructions;

  /// Formasi efektif saat Out of Possession (`outOfPossessionFormation ?? formation`).
  Formation get effectiveOopFormation => outOfPossessionFormation ?? formation;

  /// True bila user mengaktifkan bentuk formasi terpisah saat bertahan.
  bool get hasSeparateOopFormation => outOfPossessionFormation != null;

  ClubTactic copyWith({
    Formation? formation,
    Mentality? mentality,
    List<int>? starterIds,
    List<int>? subIds,
    Formation? outOfPossessionFormation,
    bool clearOutOfPossessionFormation = false,
    List<int>? oopSlotOrder,
    IpTransition? ipTransition,
    OopTransition? oopTransition,
    List<PlayerIpInstruction>? ipInstructions,
    List<PlayerOopInstruction>? oopInstructions,
  }) => ClubTactic(
    clubId: clubId,
    formation: formation ?? this.formation,
    mentality: mentality ?? this.mentality,
    starterIds: starterIds ?? this.starterIds,
    subIds: subIds ?? this.subIds,
    outOfPossessionFormation:
        clearOutOfPossessionFormation
            ? null
            : (outOfPossessionFormation ?? this.outOfPossessionFormation),
    oopSlotOrder: oopSlotOrder ?? this.oopSlotOrder,
    ipTransition: ipTransition ?? this.ipTransition,
    oopTransition: oopTransition ?? this.oopTransition,
    ipInstructions: ipInstructions ?? this.ipInstructions,
    oopInstructions: oopInstructions ?? this.oopInstructions,
  );
}

enum MatchEventType {
  kickOff,
  halfTime,
  fullTime,
  chance,
  shotOff,
  save,
  goal,
  foul,
  yellow,
  red,
  substitution,
  mentality,
  offside,
  penalty,
  dive,
  varReview,
  varResult,
  goalLineTech,
}

/// Satu baris komentar laga.
class MatchEvent {
  const MatchEvent({
    required this.minute,
    required this.type,
    required this.text,
    this.isHome,
    this.playerId,
    this.assistId,
    this.extra = 0,
  });

  final int minute;
  final MatchEventType type;
  final String text;
  final bool? isHome; // null untuk peristiwa netral (kick-off, dll.)
  final int? playerId;
  final int? assistId;

  /// Menit tambahan (injury time): 0 = menit biasa, 2 = "45+2'".
  final int extra;

  /// Label menit untuk tampilan, mis. "45+2'" atau "23'".
  String get label => extra > 0 ? "$minute+$extra'" : "$minute'";
}

/// Posisi satu pemain di lapangan. Koordinat ternormalisasi 0–1:
/// [x] sepanjang lapangan (gawang kiri 0 → gawang kanan 1),
/// [y] selebar lapangan (0 atas → 1 bawah).
class PlayerDot {
  const PlayerDot({
    required this.index,
    required this.playerId,
    required this.isHome,
    required this.shirt,
    required this.x,
    required this.y,
  });

  final int index; // 0–10 tim kandang, 11–21 tim tandang
  final int playerId;
  final bool isHome;
  final int shirt;
  final double x;
  final double y;
}

/// Titik lintasan bola (ternormalisasi, sama dengan [PlayerDot]).
class BallWaypoint {
  const BallWaypoint(this.x, this.y, {this.owner = -1});

  final double x;
  final double y;

  /// Indeks pemain yang menguasai bola di titik ini; -1 = di udara / lepas.
  final int owner;
}

/// Hasil satu tick simulasi (1/6 menit permainan). Tick berjalan dengan
/// langkah tetap, terpisah dari jam permainan dan frame rate tampilan.
class TickFrame {
  const TickFrame({
    required this.tick,
    required this.minute,
    required this.from,
    required this.to,
    required this.ballFromX,
    required this.ballFromY,
    required this.ballToX,
    required this.ballToY,
    required this.ballPath,
    required this.carrierIndex,
    required this.events,
    this.offsideX,
  });

  /// Nomor tick setelah frame ini selesai (1-based, dari 1 sampai total).
  final int tick;

  /// Posisi garis offside (koordinat x) bila offside terjadi pada tick ini.
  final double? offsideX;

  /// Menit permainan tempat tick ini berada (1-based).
  final int minute;
  final List<PlayerDot> from;
  final List<PlayerDot> to;
  final double ballFromX;
  final double ballFromY;
  final double ballToX;
  final double ballToY;
  final List<BallWaypoint> ballPath;
  final int carrierIndex;
  final List<MatchEvent> events;
}

/// Hasil satu menit simulasi: posisi awal & akhir untuk animasi, bola, dan
/// peristiwa yang terjadi di menit tersebut.
class MinuteFrame {
  const MinuteFrame({
    required this.minute,
    required this.from,
    required this.to,
    required this.ballFromX,
    required this.ballFromY,
    required this.ballToX,
    required this.ballToY,
    required this.ballPath,
    required this.carrierIndex,
    required this.events,
  });

  final int minute;
  final List<PlayerDot> from;
  final List<PlayerDot> to;
  final double ballFromX;
  final double ballFromY;
  final double ballToX;
  final double ballToY;

  /// Alur bola berurutan selama menit ini (awal → setiap aksi → akhir).
  final List<BallWaypoint> ballPath;
  final int carrierIndex; // indeks pemain yang menguasai bola di akhir menit
  final List<MatchEvent> events;
}

class TeamMatchStats {
  const TeamMatchStats({
    this.possessionActions = 0,
    this.shots = 0,
    this.onTarget = 0,
    this.saves = 0,
    this.fouls = 0,
    this.yellow = 0,
    this.red = 0,
  });

  final int possessionActions;
  final int shots;
  final int onTarget;
  final int saves;
  final int fouls;
  final int yellow;
  final int red;
}

class MatchStats {
  const MatchStats({required this.home, required this.away});

  final TeamMatchStats home;
  final TeamMatchStats away;

  /// Penguasaan bola (%) berdasarkan jumlah aksi yang dimulai tiap tim.
  int get homePossession {
    final total = home.possessionActions + away.possessionActions;
    if (total == 0) return 50;
    return (home.possessionActions * 100 / total).round();
  }

  int get awayPossession => 100 - homePossession;
}

/// Ringkasan final laga 2D yang siap disimpan ke database.
class MatchResultData {
  const MatchResultData({
    required this.fixtureId,
    required this.homeClubId,
    required this.awayClubId,
    required this.homeGoals,
    required this.awayGoals,
    required this.events,
    required this.stats,
    required this.minutesPlayed,
    required this.homeScorerNames,
    required this.awayScorerNames,
    required this.matchMinutes,
  });

  /// Panjang laga sebenarnya dalam menit (termasuk waktu tambahan).
  final int matchMinutes;

  final int fixtureId;
  final String homeClubId;
  final String awayClubId;
  final int homeGoals;
  final int awayGoals;
  final List<MatchEvent> events;
  final MatchStats stats;
  final Map<int, int> minutesPlayed; // playerId → menit bermain
  final List<String> homeScorerNames;
  final List<String> awayScorerNames;
}
