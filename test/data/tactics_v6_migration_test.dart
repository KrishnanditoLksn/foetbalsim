import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/data/database/app_database.dart';
import 'package:futbol/data/repositories/tactics_repository.dart';
import 'package:futbol/data/repositories/world_repository.dart';
import 'package:futbol/domain/enums/tactics.dart';
import 'package:futbol/domain/generators/world_generator.dart';
import 'package:futbol/domain/models/game_models.dart';
import 'package:futbol/domain/models/match_models.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late String dbPath;
  final seedJson = File('assets/seed/spain.json').readAsStringSync();

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('futbol_v6_tactics_test_');
    dbPath = p.join(tempDir.path, 'save_v5.sqlite');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'migrasi save v5 -> v6 mengisi nilai default taktik dua fase dengan aman',
    () async {
      const seed = 909;
      final world = WorldGenerator.generate(seedJson: seedJson, seed: seed);
      final state = GameState(
        currentDate: WorldGenerator.seasonStart,
        managerName: 'Migrasi v6',
        clubId: 'real-madrid',
        seed: seed,
      );
      final squad =
          world.players.where((x) => x.clubId == 'real-madrid').toList();
      final starters = squad.take(11).map((x) => x.id).toList();
      final subs = squad.skip(11).take(7).map((x) => x.id).toList();

      // 1) Buat DB lalu turunkan tabel club_tactics ke bentuk v5 (tanpa 6 kolom v6).
      final first = AppDatabase(NativeDatabase(File(dbPath)));
      await WorldRepository(first).saveWorld(world, state);
      await first.customStatement('DROP TABLE club_tactics');
      await first.customStatement('''
      CREATE TABLE club_tactics (
        club_id TEXT NOT NULL PRIMARY KEY,
        formation TEXT NOT NULL,
        mentality TEXT NOT NULL,
        starter_ids TEXT NOT NULL DEFAULT '',
        sub_ids TEXT NOT NULL DEFAULT ''
      )
    ''');
      await first.customStatement(
        "INSERT INTO club_tactics (club_id, formation, mentality, starter_ids, sub_ids) "
        "VALUES ('real-madrid', 'f433', 'attacking', '${starters.join(',')}', '${subs.join(',')}')",
      );
      await first.customStatement('PRAGMA user_version = 5');
      await first.close();

      // 2) Buka ulang dengan AppDatabase v6: onUpgrade harus menambah 6 kolom baru.
      final second = AppDatabase(NativeDatabase(File(dbPath)));
      addTearDown(second.close);

      final loaded = await TacticsRepository(second).load('real-madrid');
      expect(loaded, isNotNull);
      expect(loaded!.formation, Formation.f433);
      expect(loaded.mentality, Mentality.attacking);
      expect(loaded.starterIds, starters);
      expect(loaded.subIds, subs);
      expect(loaded.outOfPossessionFormation, isNull);
      expect(loaded.effectiveOopFormation, Formation.f433);
      expect(loaded.oopSlotOrder, TacticsHelper.identitySlotOrder);
      expect(loaded.ipTransition, IpTransition.holdShape);
      expect(loaded.oopTransition, OopTransition.regroup);
      expect(loaded.ipInstructions, TacticsHelper.defaultIpInstructions);
      expect(loaded.oopInstructions, TacticsHelper.defaultOopInstructions);
    },
  );

  test(
    'simpan & muat ClubTactic lengkap (OOP terpisah, custom order, instruksi, transisi)',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = TacticsRepository(db);

      final customOrder = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
      final ipInstr =
          List<PlayerIpInstruction>.of(TacticsHelper.defaultIpInstructions)
            ..[1] = PlayerIpInstruction.getForward
            ..[6] = PlayerIpInstruction.playmaker
            ..[8] = PlayerIpInstruction.cutInside;
      final oopInstr =
          List<PlayerOopInstruction>.of(TacticsHelper.defaultOopInstructions)
            ..[2] = PlayerOopInstruction.markTighter
            ..[9] = PlayerOopInstruction.stayForward
            ..[10] = PlayerOopInstruction.pressMore;

      await repo.save(
        ClubTactic(
          clubId: 'barcelona',
          formation: Formation.f433,
          mentality: Mentality.attacking,
          starterIds: List.generate(11, (i) => i + 1),
          subIds: List.generate(7, (i) => i + 12),
          outOfPossessionFormation: Formation.f442,
          oopSlotOrder: customOrder,
          ipTransition: IpTransition.counterAttack,
          oopTransition: OopTransition.counterPress,
          ipInstructions: ipInstr,
          oopInstructions: oopInstr,
        ),
      );

      final loaded = await repo.load('barcelona');
      expect(loaded, isNotNull);
      expect(loaded!.formation, Formation.f433);
      expect(loaded.outOfPossessionFormation, Formation.f442);
      expect(loaded.effectiveOopFormation, Formation.f442);
      expect(loaded.oopSlotOrder, customOrder);
      expect(loaded.ipTransition, IpTransition.counterAttack);
      expect(loaded.oopTransition, OopTransition.counterPress);
      expect(loaded.ipInstructions[1], PlayerIpInstruction.getForward);
      expect(loaded.ipInstructions[6], PlayerIpInstruction.playmaker);
      expect(loaded.ipInstructions[8], PlayerIpInstruction.cutInside);
      expect(loaded.oopInstructions[2], PlayerOopInstruction.markTighter);
      expect(loaded.oopInstructions[9], PlayerOopInstruction.stayForward);
      expect(loaded.oopInstructions[10], PlayerOopInstruction.pressMore);

      // Kembali ke mode sinkron (outOfPossessionFormation = null)
      await repo.save(
        loaded.copyWith(
          clearOutOfPossessionFormation: true,
          oopSlotOrder: TacticsHelper.identitySlotOrder,
        ),
      );
      final synced = await repo.load('barcelona');
      expect(synced!.outOfPossessionFormation, isNull);
      expect(synced.oopSlotOrder, TacticsHelper.identitySlotOrder);
    },
  );
}
