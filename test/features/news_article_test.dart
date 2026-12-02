import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/app/providers.dart';
import 'package:futbol/app/router.dart';
import 'package:futbol/app/theme.dart';
import 'package:futbol/core/widgets/player_avatar.dart';
import 'package:futbol/data/database/app_database.dart';
import 'package:futbol/data/repositories/player_repository.dart';
import 'package:futbol/data/repositories/transfer_repository.dart';
import 'package:futbol/data/repositories/world_repository.dart';
import 'package:futbol/data/services/game_engine.dart';
import 'package:futbol/domain/generators/world_generator.dart';
import 'package:futbol/domain/models/game_models.dart';
import 'package:futbol/domain/news/news_byline.dart';
import 'package:futbol/features/news/news_article.dart';
import 'package:futbol/features/news/news_article_screen.dart';
import 'package:futbol/features/player/player_detail_screen.dart';
import 'package:futbol/features/transfer/transfer_screen.dart';
import 'package:futbol/l10n/l10n.dart';

/// Berita bursa bisa diketuk: halaman berita memuat gambar pemain, media,
/// jurnalis, dan tautan ke profil pemain (layar 360 dp).
void main() {
  final seedJson = File('assets/seed/spain.json').readAsStringSync();
  final start = WorldGenerator.seasonStart;
  late AppDatabase db;

  Future<T> io<T>(WidgetTester tester, Future<T> Function() fn) async =>
      (await tester.runAsync(fn)) as T;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> setUpWorld(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      db = AppDatabase(NativeDatabase.memory());
      final world = WorldGenerator.generate(seedJson: seedJson, seed: 5);
      await WorldRepository(db).saveWorld(
        world,
        GameState(
          currentDate: start,
          managerName: 'T',
          clubId: 'barcelona',
          seed: 5,
        ),
      );
      await GameEngine(db).ensureSeasonInitialized();
    });
    addTearDown(() => tester.runAsync(db.close));
  }

  Widget app(Widget home) => ProviderScope(
    overrides: [currentDatabaseProvider.overrideWith((ref) => db)],
    child: MaterialApp(
      theme: AppTheme.board(),
      home: home,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    ),
  );

  testWidgets('tab berita bursa → halaman berita → profil pemain', (
    tester,
  ) async {
    await setUpWorld(tester);
    final p = await io(
      tester,
      () async => (await PlayerRepository(db).squad('getafe')).first,
    );
    // Transfer AI: Getafe menjual pemain ke Sevilla.
    final body =
        Msg('news.deal', {
          'seller': 'Getafe',
          'player': p.fullName,
          'buyer': 'Sevilla',
          'fee': Msg.money(3500),
        }).encode();
    await io(
      tester,
      () => TransferRepository(db).addNews(
        date: start,
        kind: 'deal',
        body: body,
        clubIds: 'getafe,sevilla',
      ),
    );

    // Tab pertama ("Bursa hari ini") = daftar berita bursa.
    await tester.pumpWidget(app(const TransferScreen()));
    await settle(tester);

    final headline = trText(body);
    await tester.tap(find.text(headline));
    await settle(tester);

    expect(find.byType(NewsArticleScreen), findsOneWidget);
    // Gambar berita: potret pemain yang dicari lewat nama di skuad klub.
    expect(find.byType(PlayerAvatar), findsWidgets);
    expect(find.text(headline), findsOneWidget);

    final article = NewsArticle.fromTransferNews(
      (await io(tester, () => TransferRepository(db).recentNews())).first,
    );
    final byline = NewsBylines.forStory(article.key);
    expect(find.text(byline.outlet), findsOneWidget);
    expect(find.text('Oleh ${byline.journalist}'), findsOneWidget);
    expect(
      find.text(tr('news.illustration', {'outlet': byline.outlet})),
      findsOneWidget,
    );

    final link = find.byKey(const Key('news_player_link'));
    await tester.ensureVisible(link);
    await tester.pump();
    await tester.tap(link);
    await settle(tester);
    expect(find.byType(PlayerDetailScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('berita liga tanpa pemain: lambang klub, tanpa tautan pemain', (
    tester,
  ) async {
    await setUpWorld(tester);
    await tester.pumpWidget(
      app(
        NewsArticleScreen(
          article: NewsArticle.league(
            text: 'Kemenangan terbesar pekan 3: Barcelona 5–0 Getafe.',
            date: start,
            clubIds: const ['barcelona', 'getafe'],
          ),
        ),
      ),
    );
    await settle(tester);

    expect(find.byType(PlayerAvatar), findsNothing);
    expect(find.byKey(const Key('news_player_link')), findsNothing);
    expect(find.text(tr('news.clubs')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
