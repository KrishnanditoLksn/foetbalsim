import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/core/widgets/nation_flag.dart';
import 'package:futbol/domain/generators/name_pool.dart';

void main() {
  test('semua kode negara aktif di permainan punya desain bendera asli', () {
    expect(NationFlag.supportedCodes, contains('ESP'));
    for (final code in NamePool.foreignNationalities) {
      expect(
        NationFlag.supportedCodes,
        contains(code),
        reason: 'Kode $code dari NamePool.foreignNationalities harus didukung',
      );
    }
  });

  testWidgets('NationFlag merender semua kode didukung tanpa error', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final code in NationFlag.supportedCodes)
                  NationFlag(code, height: 16, showCode: true),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('ESP'), findsOneWidget);
    expect(find.text('ARG'), findsOneWidget);
    expect(find.text('CRO'), findsOneWidget);
  });

  testWidgets('NationFlag menangani kode tak dikenal dengan fallback rapi', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: NationFlag('xyz', height: 18))),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('XYZ'), findsOneWidget);
  });
}
