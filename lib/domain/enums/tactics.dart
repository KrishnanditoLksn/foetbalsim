import 'dart:math' as math;

import '../../l10n/l10n.dart';

/// Mentalitas tim. [attackBias] mengalikan frekuensi serangan, [pushShift]
/// menggeser garis tim ke depan (+) atau ke belakang (−) sebagai fraksi lapangan.
enum Mentality {
  defensive(0.8, -0.05),
  balanced(1.0, 0.0),
  attacking(1.25, 0.05);

  const Mentality(this.attackBias, this.pushShift);

  String get label => tr('mentality.$name');
  final double attackBias;
  final double pushShift;
}

/// Kelompok posisi dalam slot formasi (kedalaman dari gawang sendiri).
enum SlotRole { gk, def, mid, fwd }

/// Satu slot di formasi. [depth] 0 = gawang sendiri, 1 = gawang lawan;
/// [lateral] 0 = sisi kiri, 1 = sisi kanan (pandangan tim kandang).
class FormationSlot {
  const FormationSlot(this.role, this.depth, this.lateral, this.label);

  final SlotRole role;
  final double depth;
  final double lateral;
  final String label;
}

/// Formasi yang tersedia. Urutan [slots] = urutan starter di [ClubTactic].
enum Formation {
  f442('4-4-2', [
    FormationSlot(SlotRole.gk, 0.04, 0.5, 'GK'),
    FormationSlot(SlotRole.def, 0.22, 0.15, 'DL'),
    FormationSlot(SlotRole.def, 0.20, 0.38, 'DC'),
    FormationSlot(SlotRole.def, 0.20, 0.62, 'DC'),
    FormationSlot(SlotRole.def, 0.22, 0.85, 'DR'),
    FormationSlot(SlotRole.mid, 0.46, 0.15, 'ML'),
    FormationSlot(SlotRole.mid, 0.42, 0.38, 'MC'),
    FormationSlot(SlotRole.mid, 0.42, 0.62, 'MC'),
    FormationSlot(SlotRole.mid, 0.46, 0.85, 'MR'),
    FormationSlot(SlotRole.fwd, 0.72, 0.38, 'ST'),
    FormationSlot(SlotRole.fwd, 0.72, 0.62, 'ST'),
  ]),
  f433('4-3-3', [
    FormationSlot(SlotRole.gk, 0.04, 0.5, 'GK'),
    FormationSlot(SlotRole.def, 0.22, 0.15, 'DL'),
    FormationSlot(SlotRole.def, 0.20, 0.38, 'DC'),
    FormationSlot(SlotRole.def, 0.20, 0.62, 'DC'),
    FormationSlot(SlotRole.def, 0.22, 0.85, 'DR'),
    FormationSlot(SlotRole.mid, 0.42, 0.30, 'MC'),
    FormationSlot(SlotRole.mid, 0.46, 0.50, 'DMC'),
    FormationSlot(SlotRole.mid, 0.42, 0.70, 'MC'),
    FormationSlot(SlotRole.fwd, 0.72, 0.18, 'AML'),
    FormationSlot(SlotRole.fwd, 0.76, 0.50, 'ST'),
    FormationSlot(SlotRole.fwd, 0.72, 0.82, 'AMR'),
  ]),
  f4231('4-2-3-1', [
    FormationSlot(SlotRole.gk, 0.04, 0.5, 'GK'),
    FormationSlot(SlotRole.def, 0.22, 0.15, 'DL'),
    FormationSlot(SlotRole.def, 0.20, 0.38, 'DC'),
    FormationSlot(SlotRole.def, 0.20, 0.62, 'DC'),
    FormationSlot(SlotRole.def, 0.22, 0.85, 'DR'),
    FormationSlot(SlotRole.mid, 0.36, 0.38, 'DMC'),
    FormationSlot(SlotRole.mid, 0.36, 0.62, 'DMC'),
    FormationSlot(SlotRole.mid, 0.56, 0.18, 'AML'),
    FormationSlot(SlotRole.mid, 0.60, 0.50, 'AMC'),
    FormationSlot(SlotRole.mid, 0.56, 0.82, 'AMR'),
    FormationSlot(SlotRole.fwd, 0.76, 0.50, 'ST'),
  ]),
  f352('3-5-2', [
    FormationSlot(SlotRole.gk, 0.04, 0.5, 'GK'),
    FormationSlot(SlotRole.def, 0.20, 0.28, 'DC'),
    FormationSlot(SlotRole.def, 0.18, 0.50, 'DC'),
    FormationSlot(SlotRole.def, 0.20, 0.72, 'DC'),
    FormationSlot(SlotRole.mid, 0.44, 0.10, 'ML'),
    FormationSlot(SlotRole.mid, 0.40, 0.32, 'MC'),
    FormationSlot(SlotRole.mid, 0.46, 0.50, 'DMC'),
    FormationSlot(SlotRole.mid, 0.40, 0.68, 'MC'),
    FormationSlot(SlotRole.mid, 0.44, 0.90, 'MR'),
    FormationSlot(SlotRole.fwd, 0.72, 0.38, 'ST'),
    FormationSlot(SlotRole.fwd, 0.72, 0.62, 'ST'),
  ]),
  f532('5-3-2', [
    FormationSlot(SlotRole.gk, 0.04, 0.5, 'GK'),
    FormationSlot(SlotRole.def, 0.22, 0.08, 'DL'),
    FormationSlot(SlotRole.def, 0.18, 0.28, 'DC'),
    FormationSlot(SlotRole.def, 0.18, 0.50, 'DC'),
    FormationSlot(SlotRole.def, 0.18, 0.72, 'DC'),
    FormationSlot(SlotRole.def, 0.22, 0.92, 'DR'),
    FormationSlot(SlotRole.mid, 0.42, 0.30, 'MC'),
    FormationSlot(SlotRole.mid, 0.46, 0.50, 'DMC'),
    FormationSlot(SlotRole.mid, 0.42, 0.70, 'MC'),
    FormationSlot(SlotRole.fwd, 0.72, 0.38, 'ST'),
    FormationSlot(SlotRole.fwd, 0.72, 0.62, 'ST'),
  ]),
  f451('4-5-1', [
    FormationSlot(SlotRole.gk, 0.04, 0.50, 'GK'),
    FormationSlot(SlotRole.def, 0.22, 0.15, 'DL'),
    FormationSlot(SlotRole.def, 0.20, 0.38, 'DC'),
    FormationSlot(SlotRole.def, 0.20, 0.62, 'DC'),
    FormationSlot(SlotRole.def, 0.22, 0.85, 'DR'),
    FormationSlot(SlotRole.mid, 0.46, 0.14, 'ML'),
    FormationSlot(SlotRole.mid, 0.42, 0.34, 'MC'),
    FormationSlot(SlotRole.mid, 0.38, 0.50, 'DMC'),
    FormationSlot(SlotRole.mid, 0.42, 0.66, 'MC'),
    FormationSlot(SlotRole.mid, 0.46, 0.86, 'MR'),
    FormationSlot(SlotRole.fwd, 0.74, 0.50, 'ST'),
  ]),
  f343('3-4-3', [
    FormationSlot(SlotRole.gk, 0.04, 0.50, 'GK'),
    FormationSlot(SlotRole.def, 0.20, 0.28, 'DC'),
    FormationSlot(SlotRole.def, 0.18, 0.50, 'DC'),
    FormationSlot(SlotRole.def, 0.20, 0.72, 'DC'),
    FormationSlot(SlotRole.mid, 0.46, 0.14, 'ML'),
    FormationSlot(SlotRole.mid, 0.42, 0.38, 'MC'),
    FormationSlot(SlotRole.mid, 0.42, 0.62, 'MC'),
    FormationSlot(SlotRole.mid, 0.46, 0.86, 'MR'),
    FormationSlot(SlotRole.fwd, 0.72, 0.18, 'AML'),
    FormationSlot(SlotRole.fwd, 0.76, 0.50, 'ST'),
    FormationSlot(SlotRole.fwd, 0.72, 0.82, 'AMR'),
  ]);

  const Formation(this.label, this.slots);

  final String label;
  final List<FormationSlot> slots;
}

/// Instruksi pemain saat tim menguasai bola (In Possession).
enum PlayerIpInstruction {
  balanced,
  holdPosition,
  getForward,
  cutInside,
  stayWide,
  playmaker;

  String get label => tr('tactics.ipInstr.$name');
  String get description => tr('tactics.ipInstrDesc.$name');
}

/// Instruksi pemain saat tim tidak menguasai bola (Out of Possession).
enum PlayerOopInstruction {
  balanced,
  holdBlock,
  pressMore,
  markTighter,
  stayForward;

  String get label => tr('tactics.oopInstr.$name');
  String get description => tr('tactics.oopInstrDesc.$name');
}

/// Perilaku transisi saat tim baru merebut bola (tab In Possession).
enum IpTransition {
  holdShape,
  counterAttack;

  String get label => tr('tactics.ipTrans.$name');
  String get description => tr('tactics.ipTransDesc.$name');
}

/// Perilaku transisi saat tim baru kehilangan bola (tab Out of Possession).
enum OopTransition {
  regroup,
  counterPress;

  String get label => tr('tactics.oopTrans.$name');
  String get description => tr('tactics.oopTransDesc.$name');
}

/// Klasifikasi jarak perpindahan pemain antara posisi IP dan OOP.
enum TransitionDistanceLevel { normal, moderate, extreme }

/// Utilitas taktik dua fase: opsi instruksi per slot, pemetaan otomatis
/// IP ↔ OOP (Hungarian 10×10 + Squared Euclidean), dan jarak transisi.
abstract final class TacticsHelper {
  static const int slotCount = 11;

  static const List<int> identitySlotOrder = [
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
  ];

  static const List<PlayerIpInstruction> defaultIpInstructions = [
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
    PlayerIpInstruction.balanced,
  ];

  static const List<PlayerOopInstruction> defaultOopInstructions = [
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
    PlayerOopInstruction.balanced,
  ];

  /// Opsi instruksi In Possession yang relevan untuk [slot].
  static List<PlayerIpInstruction> validIpInstructions(FormationSlot slot) {
    final isFullback = slot.label == 'DL' || slot.label == 'DR';
    final isWideMid =
        slot.label == 'ML' ||
        slot.label == 'MR' ||
        slot.label == 'AML' ||
        slot.label == 'AMR';
    final isWinger = slot.label == 'AML' || slot.label == 'AMR';
    return switch (slot.role) {
      SlotRole.gk => const [
        PlayerIpInstruction.balanced,
        PlayerIpInstruction.holdPosition,
      ],
      SlotRole.def => [
        PlayerIpInstruction.balanced,
        PlayerIpInstruction.holdPosition,
        PlayerIpInstruction.getForward,
        if (isFullback) PlayerIpInstruction.cutInside,
      ],
      SlotRole.mid => [
        PlayerIpInstruction.balanced,
        PlayerIpInstruction.holdPosition,
        PlayerIpInstruction.getForward,
        PlayerIpInstruction.playmaker,
        if (isWideMid) PlayerIpInstruction.stayWide,
        if (isWideMid) PlayerIpInstruction.cutInside,
      ],
      SlotRole.fwd => [
        PlayerIpInstruction.balanced,
        PlayerIpInstruction.getForward,
        PlayerIpInstruction.cutInside,
        if (isWinger) PlayerIpInstruction.stayWide,
        PlayerIpInstruction.playmaker,
      ],
    };
  }

  /// Opsi instruksi Out of Possession yang relevan untuk [slot].
  static List<PlayerOopInstruction> validOopInstructions(FormationSlot slot) {
    return switch (slot.role) {
      SlotRole.gk => const [PlayerOopInstruction.balanced],
      SlotRole.def => const [
        PlayerOopInstruction.balanced,
        PlayerOopInstruction.holdBlock,
        PlayerOopInstruction.pressMore,
        PlayerOopInstruction.markTighter,
      ],
      SlotRole.mid => const [
        PlayerOopInstruction.balanced,
        PlayerOopInstruction.holdBlock,
        PlayerOopInstruction.pressMore,
        PlayerOopInstruction.markTighter,
      ],
      SlotRole.fwd => const [
        PlayerOopInstruction.balanced,
        PlayerOopInstruction.pressMore,
        PlayerOopInstruction.holdBlock,
        PlayerOopInstruction.stayForward,
      ],
    };
  }

  /// Menormalisasi 11 instruksi IP agar panjangnya 11 dan setiap slot hanya
  /// menyimpan instruksi yang valid terhadap [ipFormation].
  static List<PlayerIpInstruction> normalizeIpInstructions(
    List<PlayerIpInstruction> raw,
    Formation ipFormation,
  ) {
    return List<PlayerIpInstruction>.generate(slotCount, (i) {
      final current =
          i < raw.length ? raw[i] : PlayerIpInstruction.balanced;
      final allowed = validIpInstructions(ipFormation.slots[i]);
      return allowed.contains(current) ? current : PlayerIpInstruction.balanced;
    });
  }

  /// Menormalisasi 11 instruksi OOP agar panjangnya 11 dan setiap pemain `i`
  /// hanya menyimpan instruksi yang valid terhadap slot OOP `oopSlotOrder[i]`.
  static List<PlayerOopInstruction> normalizeOopInstructions(
    List<PlayerOopInstruction> raw,
    Formation oopFormation,
    List<int> oopSlotOrder,
  ) {
    final order =
        isValidOopSlotOrder(oopSlotOrder) ? oopSlotOrder : identitySlotOrder;
    return List<PlayerOopInstruction>.generate(slotCount, (i) {
      final current =
          i < raw.length ? raw[i] : PlayerOopInstruction.balanced;
      final allowed = validOopInstructions(oopFormation.slots[order[i]]);
      return allowed.contains(current)
          ? current
          : PlayerOopInstruction.balanced;
    });
  }

  /// Memvalidasi permutasi 11 slot OOP (`0..10`, dengan GK terkunci di `0`).
  static bool isValidOopSlotOrder(List<int> order) {
    if (order.length != slotCount || order[0] != 0) return false;
    final seen = <int>{};
    for (final v in order) {
      if (v < 0 || v >= slotCount || !seen.add(v)) return false;
    }
    return seen.length == slotCount;
  }

  /// Memastikan `oopSlotOrder` selalu valid; fallback ke identitas jika mode
  /// sinkron atau ke auto-mapping Hungarian jika data rusak / kosong.
  static List<int> resolveOopSlotOrder(
    List<int> raw,
    Formation ip,
    Formation? oop,
  ) {
    if (oop == null) return List<int>.of(identitySlotOrder);
    if (isValidOopSlotOrder(raw)) return List<int>.of(raw);
    return computeOopSlotOrder(ip, oop);
  }

  /// Pemetaan optimal 1-ke-1 dari 10 pemain lapangan (`1..10`) antara [ip] dan
  /// [oop] menggunakan Squared Euclidean Distance + Hungarian Algorithm
  /// (Kuhn–Munkres `10 × 10`). GK terkunci pada indeks `0`.
  static List<int> computeOopSlotOrder(Formation ip, Formation oop) {
    if (ip == oop) return List<int>.of(identitySlotOrder);

    const n = 10;
    const scale = 1000000;
    final cost = List<List<int>>.generate(n, (r) {
      final a = ip.slots[r + 1];
      return List<int>.generate(n, (c) {
        final b = oop.slots[c + 1];
        final dx = a.depth - b.depth;
        final dy = a.lateral - b.lateral;
        return ((dx * dx + dy * dy) * scale).round();
      });
    });

    // Algoritma Hungarian 1-indexed (Kuhn–Munkres / Jonker–Volgenant potentials)
    // memakai aritmetika integer agar deterministik tanpa drift floating-point.
    const inf = 1 << 60;
    final u = List<int>.filled(n + 1, 0);
    final v = List<int>.filled(n + 1, 0);
    final p = List<int>.filled(n + 1, 0);
    final way = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= n; i++) {
      p[0] = i;
      var j0 = 0;
      final minv = List<int>.filled(n + 1, inf);
      final used = List<bool>.filled(n + 1, false);
      do {
        used[j0] = true;
        final i0 = p[j0];
        var delta = inf;
        var j1 = 0;
        for (var j = 1; j <= n; j++) {
          if (!used[j]) {
            final cur = cost[i0 - 1][j - 1] - u[i0] - v[j];
            if (cur < minv[j]) {
              minv[j] = cur;
              way[j] = j0;
            }
            if (minv[j] < delta) {
              delta = minv[j];
              j1 = j;
            }
          }
        }
        for (var j = 0; j <= n; j++) {
          if (used[j]) {
            u[p[j]] += delta;
            v[j] -= delta;
          } else {
            minv[j] -= delta;
          }
        }
        j0 = j1;
      } while (p[j0] != 0);

      do {
        final j1 = way[j0];
        p[j0] = p[j1];
        j0 = j1;
      } while (j0 != 0);
    }

    final result = List<int>.filled(slotCount, 0);
    for (var j = 1; j <= n; j++) {
      result[p[j]] = j;
    }
    return result;
  }

  /// Jarak Euclidean murni antara posisi slot IP ke-[ipSlotIndex] dan slot OOP
  /// ke-[oopSlotIndex].
  static double transitionDistance(
    Formation ip,
    Formation oop,
    int ipSlotIndex,
    int oopSlotIndex,
  ) {
    final a = ip.slots[ipSlotIndex];
    final b = oop.slots[oopSlotIndex];
    final dx = a.depth - b.depth;
    final dy = a.lateral - b.lateral;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Klasifikasi jarak transisi sesuai ambang batas README_TACTICS.md §B.3.6.
  static TransitionDistanceLevel classifyTransitionDistance(double distance) {
    if (distance <= 0.25) return TransitionDistanceLevel.normal;
    if (distance <= 0.38) return TransitionDistanceLevel.moderate;
    return TransitionDistanceLevel.extreme;
  }
}
