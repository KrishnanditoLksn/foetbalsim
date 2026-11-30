import 'package:drift/drift.dart';

import '../../domain/enums/tactics.dart';
import '../../domain/models/match_models.dart';
import '../database/app_database.dart';

/// Simpan/muat taktik & lineup per klub (tabel ClubTactics).
class TacticsRepository {
  TacticsRepository(this._db);

  final AppDatabase _db;

  Future<ClubTactic?> load(String clubId) async {
    final row =
        await (_db.select(_db.clubTactics)
          ..where((t) => t.clubId.equals(clubId))).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  Future<void> save(ClubTactic t) {
    final order = TacticsHelper.resolveOopSlotOrder(
      t.oopSlotOrder,
      t.formation,
      t.outOfPossessionFormation,
    );
    final ipInstr = TacticsHelper.normalizeIpInstructions(
      t.ipInstructions,
      t.formation,
    );
    final oopInstr = TacticsHelper.normalizeOopInstructions(
      t.oopInstructions,
      t.effectiveOopFormation,
      order,
    );
    return _db
        .into(_db.clubTactics)
        .insertOnConflictUpdate(
          ClubTacticsCompanion.insert(
            clubId: t.clubId,
            formation: t.formation,
            mentality: t.mentality,
            starterIds: Value(t.starterIds.join(',')),
            subIds: Value(t.subIds.join(',')),
            oopFormation: Value(t.outOfPossessionFormation),
            oopSlotOrder: Value(order.join(',')),
            ipTransition: Value(t.ipTransition.name),
            oopTransition: Value(t.oopTransition.name),
            ipInstructions: Value(ipInstr.map((e) => e.name).join(',')),
            oopInstructions: Value(oopInstr.map((e) => e.name).join(',')),
          ),
        );
  }

  static List<int> parseIds(String raw) {
    if (raw.isEmpty) return const [];
    final out = <int>[];
    for (final part in raw.split(',')) {
      final v = int.tryParse(part.trim());
      if (v != null) out.add(v);
    }
    return out;
  }

  static IpTransition parseIpTransition(String raw) {
    for (final v in IpTransition.values) {
      if (v.name == raw) return v;
    }
    return IpTransition.holdShape;
  }

  static OopTransition parseOopTransition(String raw) {
    for (final v in OopTransition.values) {
      if (v.name == raw) return v;
    }
    return OopTransition.regroup;
  }

  static List<PlayerIpInstruction> parseIpInstructions(
    String raw,
    Formation ipFormation,
  ) {
    if (raw.isEmpty) {
      return List<PlayerIpInstruction>.of(TacticsHelper.defaultIpInstructions);
    }
    final parts = raw.split(',');
    final parsed = <PlayerIpInstruction>[
      for (final p in parts)
        PlayerIpInstruction.values.firstWhere(
          (e) => e.name == p.trim(),
          orElse: () => PlayerIpInstruction.balanced,
        ),
    ];
    return TacticsHelper.normalizeIpInstructions(parsed, ipFormation);
  }

  static List<PlayerOopInstruction> parseOopInstructions(
    String raw,
    Formation oopFormation,
    List<int> oopSlotOrder,
  ) {
    if (raw.isEmpty) {
      return List<PlayerOopInstruction>.of(
        TacticsHelper.defaultOopInstructions,
      );
    }
    final parts = raw.split(',');
    final parsed = <PlayerOopInstruction>[
      for (final p in parts)
        PlayerOopInstruction.values.firstWhere(
          (e) => e.name == p.trim(),
          orElse: () => PlayerOopInstruction.balanced,
        ),
    ];
    return TacticsHelper.normalizeOopInstructions(
      parsed,
      oopFormation,
      oopSlotOrder,
    );
  }

  static ClubTactic _map(ClubTacticRow r) {
    final oop = r.oopFormation;
    final effectiveOop = oop ?? r.formation;
    final slotOrder = TacticsHelper.resolveOopSlotOrder(
      parseIds(r.oopSlotOrder),
      r.formation,
      oop,
    );
    return ClubTactic(
      clubId: r.clubId,
      formation: r.formation,
      mentality: r.mentality,
      starterIds: parseIds(r.starterIds),
      subIds: parseIds(r.subIds),
      outOfPossessionFormation: oop,
      oopSlotOrder: slotOrder,
      ipTransition: parseIpTransition(r.ipTransition),
      oopTransition: parseOopTransition(r.oopTransition),
      ipInstructions: parseIpInstructions(r.ipInstructions, r.formation),
      oopInstructions: parseOopInstructions(
        r.oopInstructions,
        effectiveOop,
        slotOrder,
      ),
    );
  }
}
