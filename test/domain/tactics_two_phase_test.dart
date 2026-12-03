import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/domain/enums/tactics.dart';

void main() {
  group('Formations & f352 label fix', () {
    test('f352 memiliki label ML di kiri (idx 4) dan MR di kanan (idx 8)', () {
      expect(Formation.f352.slots[4].lateral, 0.10);
      expect(Formation.f352.slots[4].label, 'ML');
      expect(Formation.f352.slots[8].lateral, 0.90);
      expect(Formation.f352.slots[8].label, 'MR');
    });

    test(
      'formasi baru f451 dan f343 memiliki 11 slot dengan struktur lini benar',
      () {
        expect(Formation.f451.slots.length, 11);
        expect(
          Formation.f451.slots.where((s) => s.role == SlotRole.def).length,
          4,
        );
        expect(
          Formation.f451.slots.where((s) => s.role == SlotRole.mid).length,
          5,
        );
        expect(
          Formation.f451.slots.where((s) => s.role == SlotRole.fwd).length,
          1,
        );

        expect(Formation.f343.slots.length, 11);
        expect(
          Formation.f343.slots.where((s) => s.role == SlotRole.def).length,
          3,
        );
        expect(
          Formation.f343.slots.where((s) => s.role == SlotRole.mid).length,
          4,
        );
        expect(
          Formation.f343.slots.where((s) => s.role == SlotRole.fwd).length,
          3,
        );
      },
    );
  });

  group('Auto-mapping oopSlotOrder (Hungarian 10x10)', () {
    test(
      '4-3-3 IP -> 4-4-2 OOP menghasilkan pemetaan optimal bebas silang',
      () {
        final order = TacticsHelper.computeOopSlotOrder(
          Formation.f433,
          Formation.f442,
        );
        expect(TacticsHelper.isValidOopSlotOrder(order), isTrue);
        expect(order[0], 0);
        expect(order, [0, 1, 2, 3, 4, 5, 6, 7, 9, 10, 8]);
      },
    );

    test('3-5-2 IP -> 5-3-2 OOP menurunkan dua wingback tanpa silang sisi', () {
      final order = TacticsHelper.computeOopSlotOrder(
        Formation.f352,
        Formation.f532,
      );
      expect(TacticsHelper.isValidOopSlotOrder(order), isTrue);
      expect(order[0], 0);
      expect(order, [0, 2, 3, 4, 1, 6, 7, 8, 5, 9, 10]);
    });

    test(
      'deterministik dan selalu permutasi valid 0..10 untuk semua pasangan formasi',
      () {
        for (final ip in Formation.values) {
          for (final oop in Formation.values) {
            final a = TacticsHelper.computeOopSlotOrder(ip, oop);
            final b = TacticsHelper.computeOopSlotOrder(ip, oop);
            expect(a, b);
            expect(TacticsHelper.isValidOopSlotOrder(a), isTrue);
            expect(a[0], 0);
            if (ip == oop) {
              expect(a, TacticsHelper.identitySlotOrder);
            }
          }
        }
      },
    );

    test('fallback saat oopSlotOrder tidak valid', () {
      // Kosong / panjang salah / duplikat / GK tidak di 0
      expect(
        TacticsHelper.resolveOopSlotOrder(const [], Formation.f433, null),
        TacticsHelper.identitySlotOrder,
      );
      expect(
        TacticsHelper.resolveOopSlotOrder(
          const [1, 0, 2, 3, 4, 5, 6, 7, 8, 9, 10],
          Formation.f433,
          Formation.f442,
        ),
        TacticsHelper.computeOopSlotOrder(Formation.f433, Formation.f442),
      );
      expect(
        TacticsHelper.resolveOopSlotOrder(
          const [0, 1, 1, 3, 4, 5, 6, 7, 8, 9, 10],
          Formation.f352,
          Formation.f532,
        ),
        TacticsHelper.computeOopSlotOrder(Formation.f352, Formation.f532),
      );
    });
  });

  group('Validasi & normalisasi instruksi per SlotRole', () {
    test('opsi instruksi relevan per posisi sesuai tabel C.3', () {
      final gk = Formation.f433.slots[0];
      expect(TacticsHelper.validIpInstructions(gk), [
        PlayerIpInstruction.balanced,
        PlayerIpInstruction.holdPosition,
      ]);
      expect(TacticsHelper.validOopInstructions(gk), [
        PlayerOopInstruction.balanced,
      ]);

      final dl = Formation.f433.slots[1];
      final dc = Formation.f433.slots[2];
      expect(
        TacticsHelper.validIpInstructions(dl),
        contains(PlayerIpInstruction.cutInside),
      );
      expect(
        TacticsHelper.validIpInstructions(dc),
        isNot(contains(PlayerIpInstruction.cutInside)),
      );

      final aml = Formation.f433.slots[8];
      final st = Formation.f433.slots[9];
      expect(
        TacticsHelper.validIpInstructions(aml),
        contains(PlayerIpInstruction.stayWide),
      );
      expect(
        TacticsHelper.validIpInstructions(st),
        isNot(contains(PlayerIpInstruction.stayWide)),
      );
      expect(
        TacticsHelper.validOopInstructions(st),
        contains(PlayerOopInstruction.stayForward),
      );
      expect(
        TacticsHelper.validOopInstructions(dc),
        isNot(contains(PlayerOopInstruction.stayForward)),
      );
    });

    test('auto-reset instruksi tidak relevan saat ganti formasi', () {
      // Pada 4-3-3 slot 8 adalah AML (FWD) -> stayWide valid di IP, stayForward valid di OOP.
      final ipRaw = List<PlayerIpInstruction>.of(
        TacticsHelper.defaultIpInstructions,
      )..[8] = PlayerIpInstruction.stayWide;
      final oopRaw = List<PlayerOopInstruction>.of(
        TacticsHelper.defaultOopInstructions,
      )..[10] = PlayerOopInstruction.stayForward;

      // Pindah ke 5-3-2: slot 8 adalah MC (MID) -> stayWide tidak valid untuk MC.
      final normIp = TacticsHelper.normalizeIpInstructions(
        ipRaw,
        Formation.f532,
      );
      expect(normIp[8], PlayerIpInstruction.balanced);

      // Pada 4-3-3 -> 4-4-2, pemain 10 (AMR) dipetakan ke slot OOP 8 (MR, MID),
      // sehingga stayForward tidak lagi valid untuk slot OOP tersebut.
      final order = TacticsHelper.computeOopSlotOrder(
        Formation.f433,
        Formation.f442,
      );
      final normOop = TacticsHelper.normalizeOopInstructions(
        oopRaw,
        Formation.f442,
        order,
      );
      expect(normOop[10], PlayerOopInstruction.balanced);
    });
  });

  group('Klasifikasi jarak transisi', () {
    test('normal <= 0.25, moderate 0.26..0.38, extreme > 0.38', () {
      expect(
        TacticsHelper.classifyTransitionDistance(0.0),
        TransitionDistanceLevel.normal,
      );
      expect(
        TacticsHelper.classifyTransitionDistance(0.25),
        TransitionDistanceLevel.normal,
      );
      expect(
        TacticsHelper.classifyTransitionDistance(0.26),
        TransitionDistanceLevel.moderate,
      );
      expect(
        TacticsHelper.classifyTransitionDistance(0.38),
        TransitionDistanceLevel.moderate,
      );
      expect(
        TacticsHelper.classifyTransitionDistance(0.39),
        TransitionDistanceLevel.extreme,
      );
    });

    test(
      'hitung jarak transisi AMR (4-3-3) -> MR (4-4-2) tergolong moderate',
      () {
        final d = TacticsHelper.transitionDistance(
          Formation.f433,
          Formation.f442,
          10,
          8,
        );
        expect(d, closeTo(0.2617, 0.002));
        expect(
          TacticsHelper.classifyTransitionDistance(d),
          TransitionDistanceLevel.moderate,
        );
      },
    );
  });
}
