import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/domain/enums/tactics.dart';
import 'package:futbol/domain/generators/world_generator.dart';
import 'package:futbol/domain/match/lineup_builder.dart';
import 'package:futbol/domain/match/match_engine_2d.dart';
import 'package:futbol/domain/models/game_models.dart';
import 'package:futbol/features/match/match_tactics_sheet.dart';
import 'package:futbol/l10n/l10n.dart';

void main() {
  final seedJson = File('assets/seed/spain.json').readAsStringSync();
  final world = WorldGenerator.generate(seedJson: seedJson, seed: 7);
  List<Player> squadOf(String id) =>
      world.players.where((p) => p.clubId == id).toList();

  MatchSession createSession({Formation ip = Formation.f433, Formation? oop}) {
    final h = LineupBuilder.auto(squadOf('real-madrid'), ip);
    final a = LineupBuilder.auto(squadOf('barcelona'), Formation.f442);
    return MatchSession(
      seed: 19,
      fixtureId: 101,
      home: MatchTeamSetup(
        clubId: 'real-madrid',
        name: 'Real Madrid',
        formation: ip,
        mentality: Mentality.balanced,
        starters: h.starters,
        bench: h.bench,
        outOfPossessionFormation: oop,
      ),
      away: MatchTeamSetup(
        clubId: 'barcelona',
        name: 'Barcelona',
        formation: Formation.f442,
        mentality: Mentality.balanced,
        starters: a.starters,
        bench: a.bench,
      ),
    );
  }

  group('MatchSession live IP/OOP tactics', () {
    test(
      'updateTactics updates IP, OOP, transitions, and instructions live',
      () {
        final session = createSession();
        expect(session.ipFormation(true), Formation.f433);
        expect(session.oopFormation(true), isNull);
        expect(session.effectiveOopFormation(true), Formation.f433);

        session.updateTactics(
          true,
          ipFormation: Formation.f352,
          oopFormation: Formation.f532,
          ipTransition: IpTransition.counterAttack,
          oopTransition: OopTransition.counterPress,
        );

        expect(session.ipFormation(true), Formation.f352);
        expect(session.oopFormation(true), Formation.f532);
        expect(session.effectiveOopFormation(true), Formation.f532);
        expect(session.ipTransition(true), IpTransition.counterAttack);
        expect(session.oopTransition(true), OopTransition.counterPress);
        expect(
          TacticsHelper.isValidOopSlotOrder(session.oopSlotOrder(true)),
          isTrue,
        );
        expect(session.oopSlotOrder(true)[0], 0);

        // Step through several minutes to confirm simulation runs smoothly
        for (var i = 0; i < 10; i++) {
          session.step();
        }
        expect(session.minute, 10);

        // Clear separate OOP formation returns to synced mode
        session.updateTactics(true, clearOopFormation: true);
        expect(session.oopFormation(true), isNull);
        expect(session.oopSlotOrder(true), TacticsHelper.identitySlotOrder);
      },
    );

    test('swapPitchSlots exchanges two starters without consuming a sub', () {
      final session = createSession(ip: Formation.f442);
      final before = session.lineupSlots(true);
      final p5 = before[5].player.id;
      final p8 = before[8].player.id;

      session.swapPitchSlots(true, 5, 8);
      final after = session.lineupSlots(true);
      expect(after[5].player.id, p8);
      expect(after[8].player.id, p5);
      expect(session.subsUsed(true), 0);
    });
  });

  group('MatchTacticsSheet widget', () {
    testWidgets('allows switching IP/OOP tabs and editing tactics live', (
      tester,
    ) async {
      final session = createSession(ip: Formation.f433);
      final club = world.clubs.firstWhere((c) => c.id == 'real-madrid');
      var changeCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MatchTacticsSheet(
              session: session,
              isHome: true,
              club: club,
              onChanged: () => changeCount++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch IP transition to Counter-Attack
      await tester.tap(find.text(IpTransition.counterAttack.label));
      await tester.pumpAndSettle();
      expect(session.ipTransition(true), IpTransition.counterAttack);
      expect(changeCount, greaterThan(0));

      // Switch to Out of Possession tab
      await tester.tap(find.text(tr('tactics.tabOop')));
      await tester.pumpAndSettle();

      // Enable separate OOP formation toggle
      await tester.tap(
        find.byKey(const Key('match_tactics_separate_oop_switch')),
      );
      await tester.pumpAndSettle();
      expect(session.oopFormation(true), isNotNull);

      // Switch OOP transition to Counter-Press
      await tester.tap(find.text(OopTransition.counterPress.label));
      await tester.pumpAndSettle();
      expect(session.oopTransition(true), OopTransition.counterPress);
    });
  });
}
