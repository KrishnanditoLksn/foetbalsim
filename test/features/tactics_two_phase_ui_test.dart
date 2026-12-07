import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/app/providers.dart';
import 'package:futbol/app/theme.dart';
import 'package:futbol/data/database/app_database.dart';
import 'package:futbol/data/repositories/tactics_repository.dart';
import 'package:futbol/data/repositories/world_repository.dart';
import 'package:futbol/data/services/game_engine.dart';
import 'package:futbol/domain/enums/tactics.dart';
import 'package:futbol/domain/generators/world_generator.dart';
import 'package:futbol/domain/models/game_models.dart';
import 'package:futbol/features/tactics/tactics_screen.dart';
import 'package:futbol/l10n/l10n.dart';

const _us = 'real-sociedad';

void main() {
  final seedJson = File('assets/seed/spain.json').readAsStringSync();
  final start = WorldGenerator.seasonStart;

  Future<void> settle(WidgetTester tester, {int rounds = 12}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<AppDatabase> openTestDb(WidgetTester tester) async {
    late AppDatabase db;
    await tester.runAsync(() async {
      db = AppDatabase(NativeDatabase.memory());
      final world = WorldGenerator.generate(seedJson: seedJson, seed: 21);
      await WorldRepository(db).saveWorld(
        world,
        GameState(
          currentDate: start,
          managerName: 'Uji',
          clubId: _us,
          seed: 21,
        ),
      );
      await GameEngine(db).ensureSeasonInitialized();
    });
    addTearDown(() => tester.runAsync(db.close));
    return db;
  }

  Widget buildApp(AppDatabase db) => ProviderScope(
    overrides: [currentDatabaseProvider.overrideWith((ref) => db)],
    child: MaterialApp(theme: AppTheme.dark(), home: const TacticsScreen()),
  );

  testWidgets(
    'Tab IP <-> OOP, toggle formasi OOP terpisah, tukar slot OOP, dan instruksi pemain',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final db = await openTestDb(tester);
      await tester.pumpWidget(buildApp(db));
      await settle(tester);

      // 1) Awalnya berada di tab In Possession.
      expect(
        find.byKey(const Key('tactics_ip_formation_dropdown')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('tactics_separate_oop_switch')),
        findsNothing,
      );

      // 2) Pindah ke tab Out of Possession.
      await tester.tap(find.text(tr('tactics.tabOop')));
      await settle(tester);
      expect(
        find.byKey(const Key('tactics_separate_oop_switch')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('tactics_oop_formation_dropdown')),
        findsNothing,
      );

      // 3) Aktifkan toggle "Bentuk berbeda saat bertahan".
      await tester.tap(find.byKey(const Key('tactics_separate_oop_switch')));
      await settle(tester);
      expect(
        find.byKey(const Key('tactics_oop_formation_dropdown')),
        findsOneWidget,
      );

      final afterEnable = await tester.runAsync(
        () => TacticsRepository(db).load(_us),
      );
      expect(afterEnable, isNotNull);
      expect(afterEnable!.outOfPossessionFormation, isNotNull);
      expect(
        TacticsHelper.isValidOopSlotOrder(afterEnable.oopSlotOrder),
        isTrue,
      );

      // 4) Tukar dua pemain lapangan di tab OOP -> hanya oopSlotOrder yang berubah,
      //    starterIds tetap identik!
      final originalStarters = [...afterEnable.starterIds];
      final originalOrder = [...afterEnable.oopSlotOrder];

      final card1 = find.byKey(const Key('tactics_starter_1'));
      final card2 = find.byKey(const Key('tactics_starter_2'));
      await tester.scrollUntilVisible(
        card1,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(card1);
      await settle(tester, rounds: 4);
      await tester.scrollUntilVisible(
        card2,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(card2);
      await settle(tester);

      final afterOopSwap = await tester.runAsync(
        () => TacticsRepository(db).load(_us),
      );
      expect(afterOopSwap!.starterIds, originalStarters);
      expect(afterOopSwap.oopSlotOrder[1], originalOrder[2]);
      expect(afterOopSwap.oopSlotOrder[2], originalOrder[1]);

      // 5) Buka bottom sheet instruksi pemain lewat tombol ⚙ untuk pemain indeks 1,
      //    ubah instruksi IP & OOP, dan pastikan tersimpan ke repository.
      final instrBtn = find.byKey(const Key('tactics_instr_btn_1'));
      await tester.scrollUntilVisible(
        instrBtn,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(instrBtn);
      await settle(tester);

      await tester.tap(find.byKey(const Key('instr_ip_getForward')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('instr_oop_pressMore')));
      await settle(tester);

      // Tutup bottom sheet
      await tester.tap(find.byIcon(Icons.close));
      await settle(tester);

      final afterInstr = await tester.runAsync(
        () => TacticsRepository(db).load(_us),
      );
      expect(afterInstr!.ipInstructions[1], PlayerIpInstruction.getForward);
      expect(afterInstr.oopInstructions[1], PlayerOopInstruction.pressMore);

      // 6) Matikan toggle formasi OOP terpisah -> kembali ke null (sinkron).
      final separateSwitch = find.byKey(
        const Key('tactics_separate_oop_switch'),
      );
      await tester.scrollUntilVisible(
        separateSwitch,
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await settle(tester, rounds: 2);
      await tester.tap(separateSwitch);
      await settle(tester);

      final afterDisable = await tester.runAsync(
        () => TacticsRepository(db).load(_us),
      );
      expect(afterDisable!.outOfPossessionFormation, isNull);
      expect(afterDisable.oopSlotOrder, TacticsHelper.identitySlotOrder);
    },
  );
}
