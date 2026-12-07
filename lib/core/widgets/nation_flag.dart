import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// Bendera kewarganegaraan pemain yang digambar sebagai vektor (`CustomPainter`)
/// dengan rasio standar 3:2.
///
/// Mendukung penuh seluruh kode ISO-3/FIFA yang dipakai di dunia permainan
/// (`ESP` dan semua negara di `NamePool.foreignNationalities`) beserta sejumlah
/// negara sepak bola umum lainnya. Untuk kode yang belum dikenal, digambar
/// panji netral dengan kode 3 huruf agar tidak pernah kosong.
class NationFlag extends StatelessWidget {
  const NationFlag(
    this.code, {
    super.key,
    this.height = 14,
    this.showCode = false,
    this.codeStyle,
    this.gap = 5,
  });

  /// Kode negara (mis. `ESP`, `ARG`, `BRA`). Case-insensitive.
  final String code;

  /// Tinggi bendera dalam logical pixels. Lebar otomatis `height * 1.5` (3:2).
  final double height;

  /// Tampilkan kode 3 huruf di sebelah kanan bendera.
  final bool showCode;

  /// Gaya teks opsional saat [showCode] bernilai `true`.
  final TextStyle? codeStyle;

  /// Jarak antara bendera dan teks kode saat [showCode] bernilai `true`.
  final double gap;

  /// Daftar kode negara yang memiliki desain bendera vektor asli.
  static const Set<String> supportedCodes = {
    // 17 kode aktif di dunia permainan (spain.json + NamePool)
    'ESP',
    'ARG',
    'BRA',
    'FRA',
    'ENG',
    'GER',
    'ITA',
    'POR',
    'MAR',
    'NED',
    'COL',
    'URU',
    'SEN',
    'NGA',
    'BEL',
    'DEN',
    'CRO',
    // Tambahan negara sepak bola umum
    'IDN',
    'JPN',
    'KOR',
    'SUI',
    'AUT',
    'SWE',
    'NOR',
    'POL',
    'IRL',
    'CIV',
    'CMR',
    'GHA',
    'CHI',
    'PER',
    'ECU',
    'VEN',
    'USA',
    'MEX',
    'UKR',
    'TUR',
    'EGY',
    'SCO',
  };

  @override
  Widget build(BuildContext context) {
    final normalized = code.trim().toUpperCase();
    final width = height * 1.5;
    final radius = BorderRadius.circular(2);

    final flag = Semantics(
      label: normalized,
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: Chalk.line.withValues(alpha: 0.75),
              width: 0.8,
            ),
          ),
          child: ClipRRect(
            borderRadius: radius,
            child:
                supportedCodes.contains(normalized)
                    ? CustomPaint(
                      painter: _NationFlagPainter(normalized),
                      isComplex: false,
                      willChange: false,
                    )
                    : _FallbackFlag(code: normalized, height: height),
          ),
        ),
      ),
    );

    if (!showCode) return flag;

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        flag,
        SizedBox(width: gap),
        Text(
          normalized,
          style:
              codeStyle ??
              TextStyle(
                color: Chalk.dim,
                fontSize: (height * 0.92).clamp(11.0, 14.0),
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
        ),
      ],
    );
  }
}

class _FallbackFlag extends StatelessWidget {
  const _FallbackFlag({required this.code, required this.height});

  final String code;
  final double height;

  @override
  Widget build(BuildContext context) {
    final short = code.length > 3 ? code.substring(0, 3) : code;
    return ColoredBox(
      color: Chalk.boardRaised,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: Text(
              short,
              style: TextStyle(
                fontFamily: Fonts.condensed,
                color: Chalk.white,
                fontSize: (height * 0.65).clamp(7.0, 14.0),
                fontWeight: FontWeight.w700,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NationFlagPainter extends CustomPainter {
  const _NationFlagPainter(this.code);

  final String code;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    switch (code) {
      case 'ESP':
        _paintSpain(canvas, w, h);
      case 'ARG':
        _paintArgentina(canvas, w, h);
      case 'BRA':
        _paintBrazil(canvas, w, h);
      case 'FRA':
        _vStripes(canvas, w, h, const [
          Color(0xFF002395),
          Color(0xFFFFFFFF),
          Color(0xFFED2939),
        ]);
      case 'ENG':
        _paintEngland(canvas, w, h);
      case 'GER':
        _hStripes(canvas, w, h, const [
          Color(0xFF000000),
          Color(0xFFDD0000),
          Color(0xFFFFCE00),
        ]);
      case 'ITA':
        _vStripes(canvas, w, h, const [
          Color(0xFF009246),
          Color(0xFFFFFFFF),
          Color(0xFFCE2B37),
        ]);
      case 'POR':
        _paintPortugal(canvas, w, h);
      case 'MAR':
        _paintMorocco(canvas, w, h);
      case 'NED':
        _hStripes(canvas, w, h, const [
          Color(0xFFAE1C28),
          Color(0xFFFFFFFF),
          Color(0xFF21468B),
        ]);
      case 'COL':
        _hWeighted(
          canvas,
          w,
          h,
          const [Color(0xFFFCD116), Color(0xFF003893), Color(0xFFCE1126)],
          const [0.5, 0.25, 0.25],
        );
      case 'URU':
        _paintUruguay(canvas, w, h);
      case 'SEN':
        _vStripes(canvas, w, h, const [
          Color(0xFF00853F),
          Color(0xFFFDEF42),
          Color(0xFFE31B23),
        ]);
        _drawFilledStar(
          canvas,
          Offset(w * 0.5, h * 0.5),
          h * 0.16,
          const Color(0xFF00853F),
        );
      case 'NGA':
        _vStripes(canvas, w, h, const [
          Color(0xFF008751),
          Color(0xFFFFFFFF),
          Color(0xFF008751),
        ]);
      case 'BEL':
        _vStripes(canvas, w, h, const [
          Color(0xFF000000),
          Color(0xFFFDDA24),
          Color(0xFFEF3340),
        ]);
      case 'DEN':
        _paintNordic(
          canvas,
          w,
          h,
          bg: const Color(0xFFC8102E),
          cross: const Color(0xFFFFFFFF),
        );
      case 'CRO':
        _paintCroatia(canvas, w, h);
      case 'IDN':
        _hStripes(canvas, w, h, const [Color(0xFFCE1126), Color(0xFFFFFFFF)]);
      case 'JPN':
        _fill(canvas, w, h, const Color(0xFFFFFFFF));
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.3,
          Paint()..color = const Color(0xFFBC002D),
        );
      case 'KOR':
        _paintSouthKorea(canvas, w, h);
      case 'SUI':
        _fill(canvas, w, h, const Color(0xFFFF0000));
        final p = Paint()..color = const Color(0xFFFFFFFF);
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.5),
            width: h * 0.62,
            height: h * 0.2,
          ),
          p,
        );
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset(w * 0.5, h * 0.5),
            width: h * 0.2,
            height: h * 0.62,
          ),
          p,
        );
      case 'AUT':
        _hStripes(canvas, w, h, const [
          Color(0xFFED2939),
          Color(0xFFFFFFFF),
          Color(0xFFED2939),
        ]);
      case 'SWE':
        _paintNordic(
          canvas,
          w,
          h,
          bg: const Color(0xFF006AA7),
          cross: const Color(0xFFFECC02),
        );
      case 'NOR':
        _paintNordic(
          canvas,
          w,
          h,
          bg: const Color(0xFFBA0C2F),
          cross: const Color(0xFF00205B),
          fimbriation: const Color(0xFFFFFFFF),
        );
      case 'POL':
        _hStripes(canvas, w, h, const [Color(0xFFFFFFFF), Color(0xFFDC143C)]);
      case 'IRL':
        _vStripes(canvas, w, h, const [
          Color(0xFF169B62),
          Color(0xFFFFFFFF),
          Color(0xFFFF883E),
        ]);
      case 'CIV':
        _vStripes(canvas, w, h, const [
          Color(0xFFF77F00),
          Color(0xFFFFFFFF),
          Color(0xFF009E60),
        ]);
      case 'CMR':
        _vStripes(canvas, w, h, const [
          Color(0xFF007A5E),
          Color(0xFFCE1126),
          Color(0xFFFCD116),
        ]);
        _drawFilledStar(
          canvas,
          Offset(w * 0.5, h * 0.5),
          h * 0.14,
          const Color(0xFFFCD116),
        );
      case 'GHA':
        _hStripes(canvas, w, h, const [
          Color(0xFFCE1126),
          Color(0xFFFCD116),
          Color(0xFF006B3F),
        ]);
        _drawFilledStar(
          canvas,
          Offset(w * 0.5, h * 0.5),
          h * 0.15,
          const Color(0xFF000000),
        );
      case 'CHI':
        _hStripes(canvas, w, h, const [Color(0xFFFFFFFF), Color(0xFFD52B1E)]);
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w * 0.35, h * 0.5),
          Paint()..color = const Color(0xFF0039A6),
        );
        _drawFilledStar(
          canvas,
          Offset(w * 0.175, h * 0.25),
          h * 0.14,
          const Color(0xFFFFFFFF),
        );
      case 'PER':
        _vStripes(canvas, w, h, const [
          Color(0xFFD91023),
          Color(0xFFFFFFFF),
          Color(0xFFD91023),
        ]);
      case 'ECU':
        _hWeighted(
          canvas,
          w,
          h,
          const [Color(0xFFFFDD00), Color(0xFF034EA2), Color(0xFFED1C24)],
          const [0.5, 0.25, 0.25],
        );
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.14,
          Paint()..color = const Color(0xFF7B5B28),
        );
      case 'VEN':
        _hStripes(canvas, w, h, const [
          Color(0xFFFCD116),
          Color(0xFF00247D),
          Color(0xFFCF142B),
        ]);
        final starPaint = Paint()..color = const Color(0xFFFFFFFF);
        for (var i = 0; i < 7; i++) {
          final angle = -math.pi * 0.8 + i * (math.pi * 0.6 / 6);
          canvas.drawCircle(
            Offset(
              w * 0.5 + math.cos(angle) * h * 0.24,
              h * 0.62 + math.sin(angle) * h * 0.22,
            ),
            h * 0.028,
            starPaint,
          );
        }
      case 'USA':
        _paintUsa(canvas, w, h);
      case 'MEX':
        _vStripes(canvas, w, h, const [
          Color(0xFF006847),
          Color(0xFFFFFFFF),
          Color(0xFFCE1126),
        ]);
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.13,
          Paint()..color = const Color(0xFF6B4C23),
        );
      case 'UKR':
        _hStripes(canvas, w, h, const [Color(0xFF005BBB), Color(0xFFFFD500)]);
      case 'TUR':
        _fill(canvas, w, h, const Color(0xFFE30A17));
        canvas.drawCircle(
          Offset(w * 0.42, h * 0.5),
          h * 0.25,
          Paint()..color = const Color(0xFFFFFFFF),
        );
        canvas.drawCircle(
          Offset(w * 0.47, h * 0.5),
          h * 0.2,
          Paint()..color = const Color(0xFFE30A17),
        );
        _drawFilledStar(
          canvas,
          Offset(w * 0.61, h * 0.5),
          h * 0.11,
          const Color(0xFFFFFFFF),
        );
      case 'EGY':
        _hStripes(canvas, w, h, const [
          Color(0xFFCE1126),
          Color(0xFFFFFFFF),
          Color(0xFF000000),
        ]);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(w * 0.5, h * 0.5),
              width: h * 0.14,
              height: h * 0.18,
            ),
            Radius.circular(h * 0.03),
          ),
          Paint()..color = const Color(0xFFC09300),
        );
      case 'SCO':
        _fill(canvas, w, h, const Color(0xFF005EB8));
        final p =
            Paint()
              ..color = const Color(0xFFFFFFFF)
              ..strokeWidth = h * 0.2
              ..style = PaintingStyle.stroke;
        canvas.drawLine(Offset.zero, Offset(w, h), p);
        canvas.drawLine(Offset(w, 0), Offset(0, h), p);
    }
  }

  // --- Bendera khusus --------------------------------------------------------

  static void _paintSpain(Canvas canvas, double w, double h) {
    _hWeighted(
      canvas,
      w,
      h,
      const [Color(0xFFAA151B), Color(0xFFF1BF00), Color(0xFFAA151B)],
      const [0.25, 0.5, 0.25],
    );
    // Lambang negara Spanyol di sisi kiri pita kuning (x ≈ 1/3 lebar).
    final cx = w * 0.34;
    final cy = h * 0.51;
    final sw = h * 0.22;
    final sh = h * 0.25;

    // Pilar Hercules kiri & kanan.
    final pillarPaint = Paint()..color = const Color(0xFFBDBDBD);
    canvas.drawRect(
      Rect.fromLTWH(cx - sw * 0.78, cy - sh * 0.42, sw * 0.18, sh * 0.88),
      pillarPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(cx + sw * 0.6, cy - sh * 0.42, sw * 0.18, sh * 0.88),
      pillarPaint,
    );

    // Perisai berempat (merah, emas, biru).
    final shieldRect = Rect.fromCenter(
      center: Offset(cx, cy + sh * 0.05),
      width: sw,
      height: sh,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        shieldRect,
        bottomLeft: Radius.circular(sw * 0.45),
        bottomRight: Radius.circular(sw * 0.45),
      ),
      Paint()..color = const Color(0xFFAA151B),
    );
    // Kuadran kanan-atas & kiri-bawah kuning.
    canvas.drawRect(
      Rect.fromLTWH(cx, shieldRect.top, sw * 0.5, sh * 0.48),
      Paint()..color = const Color(0xFFE5C100),
    );
    canvas.drawRect(
      Rect.fromLTWH(shieldRect.left, cy + sh * 0.05, sw * 0.5, sh * 0.36),
      Paint()..color = const Color(0xFFE5C100),
    );
    // Oval biru di tengah perisai.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + sh * 0.03),
        width: sw * 0.28,
        height: sh * 0.3,
      ),
      Paint()..color = const Color(0xFF0039F0),
    );

    // Mahkota di atas perisai.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, shieldRect.top - sh * 0.18),
          width: sw * 0.9,
          height: sh * 0.28,
        ),
        Radius.circular(sh * 0.08),
      ),
      Paint()..color = const Color(0xFFAA151B),
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, shieldRect.top - sh * 0.06),
        width: sw * 0.88,
        height: sh * 0.1,
      ),
      Paint()..color = const Color(0xFFD4A017),
    );
  }

  static void _paintArgentina(Canvas canvas, double w, double h) {
    _hStripes(canvas, w, h, const [
      Color(0xFF74ACDF),
      Color(0xFFFFFFFF),
      Color(0xFF74ACDF),
    ]);
    _drawSun(
      canvas,
      Offset(w * 0.5, h * 0.5),
      h * 0.125,
      const Color(0xFFF6B40E),
      rays: 12,
    );
  }

  static void _paintBrazil(Canvas canvas, double w, double h) {
    _fill(canvas, w, h, const Color(0xFF009C3B));
    final diamond =
        Path()
          ..moveTo(w * 0.5, h * 0.12)
          ..lineTo(w * 0.88, h * 0.5)
          ..lineTo(w * 0.5, h * 0.88)
          ..lineTo(w * 0.12, h * 0.5)
          ..close();
    canvas.drawPath(diamond, Paint()..color = const Color(0xFFFFDF00));

    final center = Offset(w * 0.5, h * 0.5);
    final radius = h * 0.24;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF002776));

    // Pita putih melengkung di bola biru.
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
    );
    final band =
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = h * 0.045;
    final arc =
        Path()
          ..moveTo(center.dx - radius * 1.05, center.dy - radius * 0.12)
          ..quadraticBezierTo(
            center.dx,
            center.dy - radius * 0.38,
            center.dx + radius * 1.05,
            center.dy + radius * 0.22,
          );
    canvas.drawPath(arc, band);
    canvas.restore();
  }

  static void _paintEngland(Canvas canvas, double w, double h) {
    _fill(canvas, w, h, const Color(0xFFFFFFFF));
    final p = Paint()..color = const Color(0xFFCE1124);
    final bar = h * 0.2;
    canvas.drawRect(Rect.fromLTWH(0, (h - bar) / 2, w, bar), p);
    canvas.drawRect(Rect.fromLTWH((w - bar) / 2, 0, bar, h), p);
  }

  static void _paintPortugal(Canvas canvas, double w, double h) {
    final split = w * 0.4;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, split, h),
      Paint()..color = const Color(0xFF006600),
    );
    canvas.drawRect(
      Rect.fromLTWH(split, 0, w - split, h),
      Paint()..color = const Color(0xFFFF0000),
    );

    final center = Offset(split, h * 0.5);
    final r = h * 0.22;
    // Bola armilar emas.
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0xFFFFCC00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.055,
    );
    canvas.drawLine(
      Offset(center.dx - r, center.dy),
      Offset(center.dx + r, center.dy),
      Paint()
        ..color = const Color(0xFFFFCC00)
        ..strokeWidth = h * 0.03,
    );
    // Perisai merah & putih di tengah.
    final outerShield = Rect.fromCenter(
      center: center,
      width: r * 1.05,
      height: r * 1.25,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        outerShield,
        bottomLeft: Radius.circular(r * 0.5),
        bottomRight: Radius.circular(r * 0.5),
      ),
      Paint()..color = const Color(0xFFFF0000),
    );
    final innerShield = outerShield.deflate(h * 0.04);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        innerShield,
        bottomLeft: Radius.circular(r * 0.35),
        bottomRight: Radius.circular(r * 0.35),
      ),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    // Titik biru (quinas) di dalam perisai putih.
    canvas.drawCircle(
      center,
      h * 0.032,
      Paint()..color = const Color(0xFF003399),
    );
  }

  static void _paintMorocco(Canvas canvas, double w, double h) {
    _fill(canvas, w, h, const Color(0xFFC1272D));
    // Pentagram hijau 5 ujung (garis saling silang).
    final cx = w * 0.5;
    final cy = h * 0.5;
    final r = h * 0.25;
    final pts = <Offset>[];
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5;
      pts.add(Offset(cx + math.cos(a) * r, cy + math.sin(a) * r));
    }
    final path =
        Path()
          ..moveTo(pts[0].dx, pts[0].dy)
          ..lineTo(pts[2].dx, pts[2].dy)
          ..lineTo(pts[4].dx, pts[4].dy)
          ..lineTo(pts[1].dx, pts[1].dy)
          ..lineTo(pts[3].dx, pts[3].dy)
          ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF006233)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (h * 0.055).clamp(1.0, 3.0)
        ..strokeJoin = StrokeJoin.miter,
    );
  }

  static void _paintUruguay(Canvas canvas, double w, double h) {
    const stripes = 9;
    final sh = h / stripes;
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * sh, w, sh + 0.5),
        Paint()
          ..color =
              i.isEven ? const Color(0xFFFFFFFF) : const Color(0xFF0038A8),
      );
    }
    // Kanton putih 5 garis pertama di kiri atas.
    final cw = h * (5 / 9);
    final ch = h * (5 / 9);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, cw, ch),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    _drawSun(
      canvas,
      Offset(cw * 0.5, ch * 0.5),
      ch * 0.3,
      const Color(0xFFFCD116),
      rays: 8,
    );
  }

  static void _paintCroatia(Canvas canvas, double w, double h) {
    _hStripes(canvas, w, h, const [
      Color(0xFFFF0000),
      Color(0xFFFFFFFF),
      Color(0xFF171796),
    ]);
    // Perisai catur merah-putih (šahovnica) + mahkota biru di atasnya.
    final cx = w * 0.5;
    final sw = h * 0.34;
    final sh = h * 0.38;
    final top = h * 0.33;
    final shieldRect = Rect.fromLTWH(cx - sw / 2, top, sw, sh);

    // Mahkota kecil biru di atas perisai.
    canvas.drawRect(
      Rect.fromLTWH(cx - sw * 0.48, top - sh * 0.24, sw * 0.96, sh * 0.24),
      Paint()..color = const Color(0xFF0093DD),
    );

    final shieldPath =
        Path()..addRRect(
          RRect.fromRectAndCorners(
            shieldRect,
            bottomLeft: Radius.circular(sw * 0.45),
            bottomRight: Radius.circular(sw * 0.45),
          ),
        );
    canvas.save();
    canvas.clipPath(shieldPath);
    const cols = 5;
    const rows = 5;
    final cw = sw / cols;
    final ch = sh / rows;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawRect(
          Rect.fromLTWH(
            shieldRect.left + c * cw,
            shieldRect.top + r * ch,
            cw + 0.3,
            ch + 0.3,
          ),
          Paint()
            ..color =
                (r + c).isEven
                    ? const Color(0xFFFF0000)
                    : const Color(0xFFFFFFFF),
        );
      }
    }
    canvas.restore();
    canvas.drawPath(
      shieldPath,
      Paint()
        ..color = const Color(0xFF171796)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (h * 0.03).clamp(0.6, 1.5),
    );
  }

  static void _paintNordic(
    Canvas canvas,
    double w,
    double h, {
    required Color bg,
    required Color cross,
    Color? fimbriation,
  }) {
    _fill(canvas, w, h, bg);
    final cx = w * 0.36;
    final cy = h * 0.5;
    if (fimbriation != null) {
      final fp = Paint()..color = fimbriation;
      final outer = h * 0.26;
      canvas.drawRect(Rect.fromLTWH(0, cy - outer / 2, w, outer), fp);
      canvas.drawRect(Rect.fromLTWH(cx - outer / 2, 0, outer, h), fp);
    }
    final cp = Paint()..color = cross;
    final bar = fimbriation != null ? h * 0.14 : h * 0.18;
    canvas.drawRect(Rect.fromLTWH(0, cy - bar / 2, w, bar), cp);
    canvas.drawRect(Rect.fromLTWH(cx - bar / 2, 0, bar, h), cp);
  }

  static void _paintSouthKorea(Canvas canvas, double w, double h) {
    _fill(canvas, w, h, const Color(0xFFFFFFFF));
    final center = Offset(w * 0.5, h * 0.5);
    final r = h * 0.24;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFCD2E3A),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      0,
      math.pi,
      true,
      Paint()..color = const Color(0xFF0047A0),
    );
    // 4 trigram sudut (sederhana agar tetap terbaca pada ukuran kecil).
    final bar =
        Paint()
          ..color = const Color(0xFF000000)
          ..strokeWidth = (h * 0.055).clamp(0.8, 2.2);
    canvas.drawLine(
      Offset(w * 0.18, h * 0.28),
      Offset(w * 0.28, h * 0.14),
      bar,
    );
    canvas.drawLine(
      Offset(w * 0.72, h * 0.14),
      Offset(w * 0.82, h * 0.28),
      bar,
    );
    canvas.drawLine(
      Offset(w * 0.18, h * 0.72),
      Offset(w * 0.28, h * 0.86),
      bar,
    );
    canvas.drawLine(
      Offset(w * 0.72, h * 0.86),
      Offset(w * 0.82, h * 0.72),
      bar,
    );
  }

  static void _paintUsa(Canvas canvas, double w, double h) {
    const stripes = 13;
    final sh = h / stripes;
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * sh, w, sh + 0.5),
        Paint()
          ..color =
              i.isEven ? const Color(0xFFB22234) : const Color(0xFFFFFFFF),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w * 0.42, sh * 7),
      Paint()..color = const Color(0xFF3C3B6E),
    );
  }

  // --- Primitif bantu --------------------------------------------------------

  static void _fill(Canvas canvas, double w, double h, Color c) {
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = c);
  }

  static void _hStripes(Canvas canvas, double w, double h, List<Color> colors) {
    final sh = h / colors.length;
    for (var i = 0; i < colors.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * sh, w, sh + 0.5),
        Paint()..color = colors[i],
      );
    }
  }

  static void _hWeighted(
    Canvas canvas,
    double w,
    double h,
    List<Color> colors,
    List<double> weights,
  ) {
    var y = 0.0;
    for (var i = 0; i < colors.length; i++) {
      final sh = h * weights[i];
      canvas.drawRect(
        Rect.fromLTWH(0, y, w, sh + 0.5),
        Paint()..color = colors[i],
      );
      y += sh;
    }
  }

  static void _vStripes(Canvas canvas, double w, double h, List<Color> colors) {
    final sw = w / colors.length;
    for (var i = 0; i < colors.length; i++) {
      canvas.drawRect(
        Rect.fromLTWH(i * sw, 0, sw + 0.5, h),
        Paint()..color = colors[i],
      );
    }
  }

  static void _drawFilledStar(
    Canvas canvas,
    Offset center,
    double outerR,
    Color color,
  ) {
    final innerR = outerR * 0.382;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final a = -math.pi / 2 + i * math.pi / 5;
      final x = center.dx + math.cos(a) * r;
      final y = center.dy + math.sin(a) * r;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  static void _drawSun(
    Canvas canvas,
    Offset center,
    double radius,
    Color color, {
    int rays = 12,
  }) {
    final rayPaint =
        Paint()
          ..color = color
          ..strokeWidth = (radius * 0.22).clamp(0.6, 1.8)
          ..strokeCap = StrokeCap.round;
    for (var i = 0; i < rays; i++) {
      final a = i * 2 * math.pi / rays;
      canvas.drawLine(
        Offset(
          center.dx + math.cos(a) * radius * 0.55,
          center.dy + math.sin(a) * radius * 0.55,
        ),
        Offset(
          center.dx + math.cos(a) * radius * 1.15,
          center.dy + math.sin(a) * radius * 1.15,
        ),
        rayPaint,
      );
    }
    canvas.drawCircle(center, radius * 0.62, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_NationFlagPainter old) => old.code != code;
}
