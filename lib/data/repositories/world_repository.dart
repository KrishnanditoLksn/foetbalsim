import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../domain/generators/world_generator.dart';
import '../../domain/models/game_models.dart';
import '../database/app_database.dart';
import 'row_mappers.dart';

/// Membuat dunia baru dan menulisnya ke save (satu transaction).
class WorldRepository {
  WorldRepository(this._db);

  static const String spainSeedAsset = 'assets/seed/spain.json';
  static const String englandSeedAsset = 'assets/seed/england.json';
  static const String franceSeedAsset = 'assets/seed/france.json';

  static const List<String> worldSeedAssets = [
    spainSeedAsset,
    englandSeedAsset,
    franceSeedAsset,
  ];

  /// Roster pemain sungguhan (nama plesetan) per negara, dibuat oleh
  /// `tool/build_rosters.dart`.
  static const List<String> rosterAssets = [
    'assets/seed/rosters/spain.json',
    'assets/seed/rosters/england.json',
    'assets/seed/rosters/france.json',
  ];

  final AppDatabase _db;

  /// Memuat seed JSON. Tanpa argumen, menggabungkan seluruh negara di
  /// [worldSeedAssets] beserta roster [rosterAssets]; bila [asset]
  /// diberikan, hanya memuat file itu (tanpa roster).
  static Future<String> loadSeedJson([String? asset]) async {
    if (asset != null) return rootBundle.loadString(asset);
    final parts = await Future.wait([
      for (final path in [...worldSeedAssets, ...rosterAssets])
        rootBundle.loadString(path),
    ]);
    return mergeSeedJsons(parts);
  }

  /// Menggabungkan beberapa seed JSON (negara atau roster) menjadi satu
  /// dokumen seed. Bagian yang tidak ada di sebuah file dilewati.
  static String mergeSeedJsons(List<String> jsons) {
    final nations = <dynamic>[];
    final leagues = <dynamic>[];
    final clubs = <dynamic>[];
    final rosters = <String, dynamic>{};
    var version = 1;
    var season = '2026/27';
    for (final raw in jsons) {
      final root = jsonDecode(raw) as Map<String, dynamic>;
      version = (root['version'] as int?) ?? version;
      season = (root['season'] as String?) ?? season;
      nations.addAll(root['nations'] as List<dynamic>? ?? const []);
      leagues.addAll(root['leagues'] as List<dynamic>? ?? const []);
      clubs.addAll(root['clubs'] as List<dynamic>? ?? const []);
      rosters.addAll(root['rosters'] as Map<String, dynamic>? ?? const {});
    }
    return jsonEncode({
      'version': version,
      'season': season,
      'nations': nations,
      'leagues': leagues,
      'clubs': clubs,
      if (rosters.isNotEmpty) 'rosters': rosters,
    });
  }

  /// Generate dunia di isolate agar UI tidak macet. Hanya string + int yang
  /// dikirim masuk isolate; hasil berupa objek domain polos.
  static Future<WorldBlueprint> buildBlueprint({
    required String seedJson,
    required int seed,
  }) {
    return Isolate.run(
      () => WorldGenerator.generate(seedJson: seedJson, seed: seed),
    );
  }

  /// Menulis blueprint + game state dalam satu transaction.
  Future<void> saveWorld(WorldBlueprint world, GameState state) {
    return _db.transaction(() async {
      await _db.batch((batch) {
        batch.insertAll(_db.nations, [
          for (final n in world.nations)
            NationsCompanion.insert(id: n.id, name: n.name, code: n.code),
        ], mode: InsertMode.insertOrReplace);
        batch.insertAll(_db.leagues, [
          for (final l in world.leagues)
            LeaguesCompanion.insert(
              id: l.id,
              nationId: l.nationId,
              name: l.name,
              tier: l.tier,
              jumlahTim: l.jumlahTim,
              slotPromosi: l.slotPromosi,
              slotDegradasi: l.slotDegradasi,
              slotPlayoff: Value(l.slotPlayoff),
            ),
        ], mode: InsertMode.insertOrReplace);
        batch.insertAll(_db.clubs, [
          for (final c in world.clubs)
            ClubsCompanion.insert(
              id: c.id,
              leagueId: c.leagueId,
              name: c.name,
              shortName: c.shortName,
              primaryColor: c.primaryColor,
              secondaryColor: c.secondaryColor,
              reputation: c.reputation,
              stadiumName: c.stadiumName,
              capacity: c.capacity,
              balance: c.balance,
              transferBudget: c.transferBudget,
              wageBudget: c.wageBudget,
            ),
        ], mode: InsertMode.insertOrReplace);
        batch.insertAll(_db.players, [
          for (final p in world.players) RowMappers.playerCompanion(p),
        ], mode: InsertMode.insertOrReplace);
        batch.insertAll(_db.contracts, [
          for (final c in world.contracts)
            ContractsCompanion.insert(
              playerId: Value(c.playerId),
              clubId: c.clubId,
              wage: c.wage,
              endDate: c.endDate,
              squadStatus: c.squadStatus,
            ),
        ], mode: InsertMode.insertOrReplace);
      });

      await _db
          .into(_db.gameStates)
          .insertOnConflictUpdate(
            GameStatesCompanion.insert(
              id: const Value(1),
              currentDate: state.currentDate,
              managerName: state.managerName,
              clubId: Value(state.clubId),
              seed: state.seed,
            ),
          );
    });
  }
}
