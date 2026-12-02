import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/models/game_models.dart';
import '../../domain/models/season_models.dart';
import '../../domain/models/transfer_models.dart';
import '../../domain/models/transfer_news_payload.dart';
import '../../domain/enums/transfer.dart';
import '../../l10n/l10n.dart';

/// Satu berita yang bisa dibuka di [NewsArticleScreen]: dari Inbox, tab
/// berita bursa, atau ringkasan liga di Beranda.
class NewsArticle {
  const NewsArticle({
    required this.key,
    required this.kind,
    required this.tag,
    required this.headline,
    required this.date,
    this.paragraphs = const [],
    this.playerId,
    this.playerName,
    this.clubIds = const [],
  });

  /// Identitas stabil berita, dipakai untuk byline yang deterministik.
  final String key;

  /// deal / rumour / offer / deadline / league / transfer.
  final String kind;
  final String tag;
  final String headline;
  final DateTime? date;
  final List<String> paragraphs;

  /// Pemain dalam berita: id bila diketahui, kalau tidak dicari lewat nama
  /// di skuad [clubIds].
  final int? playerId;
  final String? playerName;

  /// Klub terkait. Klub pertama memberi warna gambar berita bila pemain
  /// tidak diketahui.
  final List<String> clubIds;

  /// Kunci pencarian pemain untuk [newsPlayerProvider].
  String get playerLookup =>
      playerId != null
          ? 'id:$playerId'
          : playerName == null
          ? ''
          : 'name:$playerName|${clubIds.join(',')}';

  /// Berita bursa dari tab "Berita" Transfer atau Beranda.
  factory NewsArticle.fromTransferNews(TransferNewsItem n) {
    final msg = Msg.tryDecode(n.body);
    final player = msg?.args['player'];
    final text = trText(n.body);
    return NewsArticle(
      key: 'tx|${n.date.millisecondsSinceEpoch}|${n.body}',
      kind: n.kind,
      tag: tr('dash.news.transfer'),
      headline: text,
      date: n.date,
      paragraphs: [
        if (_standfirstKinds.contains(n.kind)) tr('news.standfirst.${n.kind}'),
      ],
      playerName: player is String ? player : null,
      // Transfer selesai: pemain sudah di klub pembeli (klub kedua).
      clubIds:
          n.kind == 'deal' && n.clubIds.length > 1
              ? n.clubIds.reversed.toList()
              : n.clubIds,
    );
  }

  /// Pesan Inbox berisi berita transfer.
  factory NewsArticle.fromInbox(InboxMessage m, TransferNewsPayload news) {
    final kind = switch (news.status) {
      TransferNewsStatus.completed => 'deal',
      TransferNewsStatus.incomingOffer || TransferNewsStatus.offered => 'offer',
      _ => 'transfer',
    };
    return NewsArticle(
      key: 'inbox|${m.id}',
      kind: kind,
      tag: news.status.label,
      headline: trText(m.title),
      date: m.date,
      paragraphs: [
        trText(m.body),
        if (_standfirstKinds.contains(kind)) tr('news.standfirst.$kind'),
      ],
      playerId: news.playerId,
      playerName: news.playerName,
      clubIds:
          news.status.isDone
              ? [news.toClubId, news.fromClubId]
              : [news.fromClubId, news.toClubId],
    );
  }

  /// Ringkasan liga di Beranda (pemuncak, kemenangan terbesar, rentetan).
  factory NewsArticle.league({
    required String text,
    required DateTime? date,
    required List<String> clubIds,
  }) => NewsArticle(
    key: 'league|${date?.millisecondsSinceEpoch}|$text',
    kind: 'league',
    tag: tr('dash.news.league'),
    headline: text,
    date: date,
    paragraphs: [tr('news.standfirst.league')],
    clubIds: clubIds,
  );

  static const _standfirstKinds = {'deal', 'rumour', 'offer', 'deadline'};
}

/// Warna kapur penanda jenis berita.
Color newsKindColor(String kind) => switch (kind) {
  'deal' || 'transfer' => Chalk.blue,
  'rumour' => Chalk.pink,
  'offer' || 'deadline' => Chalk.yellow,
  'league' => Chalk.green,
  _ => Chalk.dim,
};

/// Pemain dalam berita. Kunci: `id:<id>` atau `name:<nama>|<klub,klub>`
/// (lihat [NewsArticle.playerLookup]). Null bila tidak ketemu.
final newsPlayerProvider = FutureProvider.family<Player?, String>((
  ref,
  lookup,
) async {
  if (lookup.startsWith('id:')) {
    final id = int.tryParse(lookup.substring(3));
    if (id == null) return null;
    return (await ref.watch(playerDetailProvider(id).future))?.player;
  }
  if (!lookup.startsWith('name:')) return null;
  final sep = lookup.indexOf('|');
  final name = lookup.substring(5, sep < 0 ? null : sep);
  final clubs =
      sep < 0
          ? const <String>[]
          : lookup.substring(sep + 1).split(',').where((c) => c.isNotEmpty);
  for (final clubId in clubs) {
    final squad = await ref.watch(squadProvider(clubId).future);
    for (final p in squad) {
      if (p.fullName == name) return p;
    }
  }
  return null;
});
