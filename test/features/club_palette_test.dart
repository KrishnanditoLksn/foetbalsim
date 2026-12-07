import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/app/theme.dart';

void main() {
  test('palet hanya hitam-putih (tanpa rona)', () {
    for (final b in Brightness.values) {
      final p = ClubPalette.of(b);
      for (final c in [
        p.board,
        p.boardDeep,
        p.boardRaised,
        p.line,
        p.ink,
        p.dim,
        p.accent,
      ]) {
        // Netral: kanal R, G, B (nyaris) sama.
        final ch = [c.r, c.g, c.b];
        final spread = ch.reduce((a, b) => a > b ? a : b) -
            ch.reduce((a, b) => a < b ? a : b);
        expect(spread, lessThan(0.1), reason: "$b $c");
      }
    }
  });

  test('gelap: papan gelap, tulisan terang; terang: sebaliknya', () {
    final d = ClubPalette.of(Brightness.dark);
    final l = ClubPalette.of(Brightness.light);
    expect(d.board.computeLuminance(), lessThan(0.05));
    expect(d.ink.computeLuminance(), greaterThan(0.9));
    expect(l.board.computeLuminance(), greaterThan(0.9));
    expect(l.ink.computeLuminance(), lessThan(0.05));
  });

  test('AppTheme.board tidak mengubah palet aktif', () {
    Chalk.palette = ClubPalette.light;
    final t = AppTheme.board(brightness: Brightness.dark);
    expect(t.brightness, Brightness.dark);
    expect(Chalk.palette, ClubPalette.light);
  });
}
