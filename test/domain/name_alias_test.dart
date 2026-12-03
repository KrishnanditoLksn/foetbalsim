import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/domain/generators/name_alias.dart';

void main() {
  test('contoh dari brief: Marcus Rashford → Markus Rashfard', () {
    expect(NameAlias.full('Marcus Rashford'), 'Markus Rashfard');
    expect(NameAlias.split('Marcus Rashford'), ('Markus', 'Rashfard'));
  });

  test('deterministik', () {
    expect(NameAlias.full('Lamine Yamal'), NameAlias.full('Lamine Yamal'));
  });

  test('nama satu kata → nama depan kosong, tetap berubah', () {
    final (first, last) = NameAlias.split('Pedri');
    expect(first, isEmpty);
    expect(last, isNot('Pedri'));
  });

  test('partikel tidak diubah, kata terpanjang yang diubah', () {
    final last = NameAlias.aliasSurname('de Jong');
    expect(last, startsWith('de '));
    expect(last, isNot('de Jong'));
  });

  test('huruf besar dan aksen tetap rapi', () {
    final out = NameAlias.full('Kylian Mbappé');
    expect(out[0], 'K');
    expect(out.split(' ').last[0], 'M');
    expect(out, isNot('Kylian Mbappé'));
  });

  test('setiap kata selalu berubah', () {
    for (final n in [
      'Jude Bellingham',
      'Vinícius Júnior',
      'Thibaut Courtois',
      'Iñaki Williams',
      'Achraf Hakimi',
      'Ousmane Dembélé',
      'Bo',
      'Xy',
    ]) {
      final parts = n.split(' ');
      final (first, last) = NameAlias.split(n);
      if (parts.length > 1) expect(first, isNot(parts.first), reason: n);
      expect(
        last,
        isNot(parts.length > 1 ? parts.skip(1).join(' ') : n),
        reason: n,
      );
    }
  });
}
