import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/club_badge.dart';
import '../../core/widgets/futbol_ui.dart';
import '../../core/widgets/player_avatar.dart';
import '../../domain/models/game_models.dart';
import '../../domain/news/news_byline.dart';
import '../../l10n/l10n.dart';
import 'news_article.dart';

/// Gaya teks berita: Poppins tebal (700) atau biasa (400).
TextStyle newsText({
  double size = 15,
  bool bold = false,
  Color? color,
  double? height,
}) => TextStyle(
  fontFamily: Fonts.news,
  fontSize: size,
  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
  color: color,
  height: height,
);

/// Membuka [article] sebagai halaman penuh.
Future<void> openNewsArticle(BuildContext context, NewsArticle article) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewsArticleScreen(article: article),
      ),
    );

/// Halaman berita: gambar pemain/klub, penanda, judul, media dan jurnalis,
/// isi, lalu pemain dan klub terkait. [actions] (opsional) tampil di bawah,
/// mis. "Lihat pemain" dari Inbox.
class NewsArticleScreen extends ConsumerWidget {
  const NewsArticleScreen({super.key, required this.article});

  final NewsArticle article;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = article;
    final clubs = ref.watch(allClubsMapProvider).valueOrNull ?? const {};
    final leagues = ref.watch(leaguesProvider).valueOrNull ?? const [];
    final player =
        a.playerLookup.isEmpty
            ? null
            : ref.watch(newsPlayerProvider(a.playerLookup)).valueOrNull;

    // Klub di gambar: klub pemain sekarang, kalau tidak klub pertama berita.
    final heroClub =
        clubs[player?.clubId] ??
        (a.clubIds.isEmpty ? null : clubs[a.clubIds.first]);
    String nation = 'ESP';
    for (final l in leagues) {
      if (l.id == heroClub?.leagueId) nation = l.nationId;
    }
    final byline = NewsBylines.forStory(a.key, nationId: nation);
    final related = [
      for (final id in a.clubIds)
        if (clubs[id] != null) clubs[id]!,
    ];
    final tagColor = newsKindColor(a.kind);

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          NewsHeroImage(
            player: player,
            club: heroClub,
            otherClub: related.length > 1 ? related[1] : null,
            caption: tr('news.illustration', {'outlet': byline.outlet}),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: a.tag,
                        style: newsText(size: 13, bold: true, color: tagColor),
                      ),
                      if (a.date != null)
                        TextSpan(
                          text: ', ${formatDateWithDay(a.date!)}',
                          style: newsText(size: 13, color: Chalk.dim),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  a.headline,
                  style: newsText(
                    size: 23,
                    bold: true,
                    color: Chalk.white,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 18),
                _Byline(byline: byline),
                const SizedBox(height: 16),
                Divider(color: Chalk.line, height: 1),
                const SizedBox(height: 16),
                for (final p in a.paragraphs)
                  if (p.trim().isNotEmpty && p != a.headline)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text(
                        p,
                        style: newsText(color: Chalk.white, height: 1.65),
                      ),
                    ),
                if (player != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      tr('news.profile', {
                        'name': player.fullName,
                        'age': player.age,
                        'pos': player.position.label,
                        'ca': player.currentAbility,
                        'value': formatMoney(player.marketValue),
                      }),
                      style: newsText(color: Chalk.white, height: 1.65),
                    ),
                  ),
                if (player != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    tr('news.inStory'),
                    style: newsText(size: 16, bold: true, color: Chalk.white),
                  ),
                  const SizedBox(height: 8),
                  _PlayerLink(player: player, club: clubs[player.clubId]),
                ],
                if (related.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  Text(
                    tr('news.clubs'),
                    style: newsText(size: 16, bold: true, color: Chalk.white),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 18,
                    runSpacing: 10,
                    children: [
                      for (final c in related)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClubBadge(club: c, size: 28),
                            const SizedBox(width: 8),
                            Text(
                              c.name,
                              style: newsText(size: 14, color: Chalk.white),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Media (tebal) dan jurnalis (biasa) dengan lencana inisial.
class _Byline extends StatelessWidget {
  const _Byline({required this.byline});

  final NewsByline byline;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Chalk.boardRaised,
            shape: BoxShape.circle,
            border: Border.all(color: Chalk.line),
          ),
          child: Text(
            byline.initials,
            style: newsText(size: 14, bold: true, color: Chalk.white),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                byline.outlet,
                style: newsText(size: 14, bold: true, color: Chalk.white),
              ),
              Text(
                tr('news.by', {'name': byline.journalist}),
                style: newsText(size: 13, color: Chalk.dim),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Baris pemain yang membuka profilnya.
class _PlayerLink extends StatelessWidget {
  const _PlayerLink({required this.player, required this.club});

  final Player player;
  final Club? club;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: const Key('news_player_link'),
      onTap:
          () => Navigator.of(
            context,
          ).pushNamed(AppRoutes.player, arguments: player.id),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Chalk.line),
            bottom: BorderSide(color: Chalk.line),
          ),
        ),
        child: Row(
          children: [
            PlayerAvatar.of(player, club: club, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.fullName,
                    style: newsText(bold: true, color: Chalk.white),
                  ),
                  Text(
                    '${player.position.label}, ${club?.name ?? ''}',
                    style: newsText(size: 13, color: Chalk.dim),
                  ),
                ],
              ),
            ),
            Text(
              '${player.currentAbility}',
              style: scoreStyle(
                size: 22,
                color: ratingColor(player.currentAbility),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, color: Chalk.dim),
          ],
        ),
      ),
    );
  }
}

/// Gambar utama berita: latar warna klub dengan garis-garis kaus, kode
/// klub besar samar, potret pemain (bila ada), dan lambang klub. Tanpa
/// pemain: lambang klub (dua klub dipisah panah) di tengah.
class NewsHeroImage extends StatelessWidget {
  const NewsHeroImage({
    super.key,
    required this.player,
    required this.club,
    required this.caption,
    this.otherClub,
  });

  final Player? player;
  final Club? club;
  final Club? otherClub;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final primary =
        club == null ? Chalk.boardRaised : colorFromHex(club!.primaryColor);
    final secondary =
        club == null ? Chalk.line : colorFromHex(club!.secondaryColor);
    final ink = AppTheme.onColor(primary);
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value:
          ink.computeLuminance() > 0.5
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 11,
            child: ColoredBox(
              color: primary,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: _StripesPainter(secondary.withValues(alpha: 0.22)),
                  ),
                  if (club != null)
                    Positioned(
                      right: -8,
                      bottom: -24,
                      child: Text(
                        club!.shortName,
                        style: TextStyle(
                          fontFamily: Fonts.condensed,
                          fontWeight: FontWeight.w700,
                          fontSize: 150,
                          height: 1,
                          color: ink.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                  if (player != null)
                    Positioned(
                      left: 20,
                      bottom: 0,
                      top: top + 44,
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: LayoutBuilder(
                          builder:
                              (context, c) => PlayerAvatar.of(
                                player!,
                                club: club,
                                size: c.maxHeight,
                                borderColor: ink.withValues(alpha: 0.35),
                              ),
                        ),
                      ),
                    )
                  else
                    Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: top),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (club != null) ClubBadge(club: club!, size: 84),
                            if (otherClub != null) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                ),
                                child: Icon(
                                  Icons.arrow_forward,
                                  color: ink.withValues(alpha: 0.8),
                                  size: 30,
                                ),
                              ),
                              ClubBadge(club: otherClub!, size: 84),
                            ],
                          ],
                        ),
                      ),
                    ),
                  if (player != null && club != null)
                    Positioned(
                      right: 18,
                      top: top + 14,
                      child: ClubBadge(club: club!, size: 52),
                    ),
                  Positioned(
                    left: 8,
                    top: top + 4,
                    child: IconButton(
                      key: const Key('news_back'),
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.28),
                      ),
                      color: Colors.white,
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(height: 4, color: secondary),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Text(caption, style: newsText(size: 11, color: Chalk.dim)),
          ),
        ],
      ),
    );
  }
}

/// Garis-garis diagonal seperti kain kaus.
class _StripesPainter extends CustomPainter {
  _StripesPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p =
        Paint()
          ..color = color
          ..strokeWidth = 18;
    for (var x = -size.height; x < size.width + size.height; x += 46) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height * 0.6, 0),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_StripesPainter old) => old.color != color;
}
