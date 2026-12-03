import 'package:flutter_test/flutter_test.dart';
import 'package:futbol/domain/generators/name_pool.dart';
import 'package:futbol/domain/news/news_byline.dart';

void main() {
  test('kunci sama → media dan jurnalis sama', () {
    final a = NewsBylines.forStory('tx|123|Barcelona membeli X');
    final b = NewsBylines.forStory('tx|123|Barcelona membeli X');
    expect(a.outlet, b.outlet);
    expect(a.journalist, b.journalist);
  });

  test('kunci berbeda menyebar ke beberapa media dan jurnalis', () {
    final bylines = [
      for (var i = 0; i < 40; i++) NewsBylines.forStory('berita-$i'),
    ];
    expect(bylines.map((b) => b.outlet).toSet().length, greaterThan(1));
    expect(bylines.map((b) => b.journalist).toSet().length, greaterThan(10));
  });

  test('nama jurnalis mengikuti negara liga', () {
    final fr = NewsBylines.forStory('k', nationId: 'FRA');
    final first = fr.journalist.split(' ').first;
    expect(NamePool.frenchFirstNames, contains(first));
    final en = NewsBylines.forStory('k', nationId: 'ENG');
    expect(
      NamePool.britishFirstNames,
      contains(en.journalist.split(' ').first),
    );
  });

  test('inisial dari nama depan dan belakang', () {
    expect(
      const NewsByline(outlet: 'O', journalist: 'Lucía Ortega').initials,
      'LO',
    );
  });
}
