import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/app/theme.dart';
import 'package:futbol/domain/models/game_models.dart';
import 'package:futbol/domain/season/club_brief.dart';
import 'package:futbol/features/new_career/club_brief_sections.dart';
import 'package:futbol/features/new_career/club_confirm_dialog.dart';

Club _club(int i, int rep) => Club(
  id: 'c$i',
  leagueId: 'l',
  name: 'Club $i',
  shortName: 'C$i',
  primaryColor: '#A50044',
  secondaryColor: '#004D98',
  reputation: rep,
  stadiumName: 'Stadion $i',
  capacity: 55926,
  balance: 150000,
  transferBudget: 100000,
  wageBudget: 250000,
);

const _league = League(
  id: 'l',
  nationId: 'n',
  name: 'Liga Uji',
  tier: 1,
  jumlahTim: 20,
  slotPromosi: 0,
  slotDegradasi: 3,
  slotPlayoff: 0,
);

void main() {
  test('pemisah ribuan', () {
    expect(ClubBriefSections.grouped(55926), contains('55'));
    expect(ClubBriefSections.grouped(55926).length, 6);
    expect(ClubBriefSections.grouped(926), '926');
  });

  final clubs = [for (var i = 0; i < 20; i++) _club(i, 95 - i * 3)];

  test('misi utama = target dewan; klub besar → penantang, bawah → bertahan', () {
    final top = ClubBrief.of(clubs.first, _league, clubs);
    expect(top.reputationRank, 1);
    expect(top.ambition, ClubAmbition.contender);
    expect(top.goals.first.main, isTrue);
    expect(top.goals.first.n, 1);
    expect(top.goals.map((g) => g.key), contains('brief.goal.europe'));

    final weak = _club(99, 20);
    final all = [...clubs.take(19), weak];
    final bottom = ClubBrief.of(weak, _league, all);
    expect(bottom.ambition, ClubAmbition.survival);
    expect(bottom.goals.map((g) => g.key), contains('brief.goal.safe'));
  });

  for (final b in Brightness.values) {
    testWidgets('dialog muat di 360×640 ($b) dan Mulai mengembalikan true', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.board(brightness: b),
          home: Builder(
            builder:
                (context) => TextButton(
                  onPressed: () async {
                    result = await showDialog<bool>(
                      context: context,
                      builder:
                          (_) => ClubConfirmDialog(
                            club: clubs.first,
                            league: _league,
                            brief: ClubBrief.of(clubs.first, _league, clubs),
                            managerName: 'Daniel',
                          ),
                    );
                  },
                  child: const Text('buka'),
                ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      expect(find.text('Club 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });
  }
}
