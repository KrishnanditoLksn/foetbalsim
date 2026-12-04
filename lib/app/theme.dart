import 'package:flutter/material.dart';

/// Satu set warna papan: hitam-putih, terang atau gelap (lihat [ClubPalette.of]).
@immutable
class ClubPalette {
  const ClubPalette({
    required this.brightness,
    required this.board,
    required this.boardDeep,
    required this.boardRaised,
    required this.line,
    required this.ink,
    required this.dim,
    required this.accent,
    required this.yellow,
    required this.red,
    required this.blue,
    required this.green,
    required this.pink,
    required this.grey,
  });

  final Brightness brightness;
  final Color board;
  final Color boardDeep;
  final Color boardRaised;
  final Color line;

  /// Warna tulisan utama ("kapur"): terang di papan gelap, gelap di papan
  /// terang.
  final Color ink;
  final Color dim;

  /// Aksen utama (tombol, indikator terpilih).
  final Color accent;

  // Kapur berwarna untuk arti tetap (kuning = hari laga/sorotan, merah =
  // keputusan menunggu/bahaya, biru = info, hijau = positif).
  final Color yellow;
  final Color red;
  final Color blue;
  final Color green;
  final Color pink;
  final Color grey;

  bool get isLight => brightness == Brightness.light;

  /// Mode gelap: hitam dan putih saja.
  static const dark = ClubPalette(
    brightness: Brightness.dark,
    board: Color(0xFF0B0B0C),
    boardDeep: Color(0xFF000000),
    boardRaised: Color(0xFF1B1B1D),
    line: Color(0xFF2E2E31),
    ink: Color(0xFFFFFFFF),
    dim: Color(0xFF9A9AA1),
    accent: Color(0xFFFFFFFF),
    yellow: Color(0xFFE8CB6A),
    red: Color(0xFFE27D6B),
    blue: Color(0xFF93C4D4),
    green: Color(0xFFA3D18F),
    pink: Color(0xFFE3A1B8),
    grey: Color(0xFF80868D),
  );

  /// Mode terang: putih dan hitam saja.
  static const light = ClubPalette(
    brightness: Brightness.light,
    board: Color(0xFFFFFFFF),
    boardDeep: Color(0xFFFFFFFF),
    boardRaised: Color(0xFFF3F3F4),
    line: Color(0xFFE5E7EB),
    ink: Color(0xFF111113),
    dim: Color(0xFF6B7280),
    accent: Color(0xFF111113),
    yellow: Color(0xFF9A6B00),
    red: Color(0xFFB83C2B),
    blue: Color(0xFF2B6A86),
    green: Color(0xFF3B7A2C),
    pink: Color(0xFFA5426A),
    grey: Color(0xFF8A8F98),
  );

  static ClubPalette of(Brightness b) => b == Brightness.dark ? dark : light;

  @override
  bool operator ==(Object other) =>
      other is ClubPalette &&
      other.brightness == brightness &&
      other.board == board &&
      other.accent == accent &&
      other.ink == ink;

  @override
  int get hashCode => Object.hash(brightness, board, accent, ink);
}

/// "Pizarra": papan taktik kapur milik manajer.
///
/// Warna papan mengikuti identitas klub yang dilatih: nilai di sini dibaca
/// dari [palette] aktif, yang diatur oleh [AppTheme.board]. Karena itu
/// nilai-nilai ini bukan `const`.
abstract final class Chalk {
  static ClubPalette palette = ClubPalette.dark;

  static Color get board => palette.board;
  static Color get boardDeep => palette.boardDeep;
  static Color get boardRaised => palette.boardRaised;
  static Color get line => palette.line;

  /// Warna tulisan utama. Namanya tetap `white` demi kompatibilitas; di papan
  /// terang (Real Madrid) warnanya gelap.
  static Color get white => palette.ink;
  static Color get dim => palette.dim;

  static Color get yellow => palette.yellow;
  static Color get red => palette.red;
  static Color get blue => palette.blue;
  static Color get green => palette.green;
  static Color get pink => palette.pink;
  static Color get grey => palette.grey;
}

/// Nama keluarga font (lihat pubspec.yaml).
abstract final class Fonts {
  static const body = 'Barlow';
  static const condensed = 'BarlowCondensed';
  static const nav = 'Poppins';

  /// Inbox dan berita: Poppins tebal (700) untuk judul, biasa (400) untuk isi.
  static const news = 'Poppins';
}

/// Alias lama: komponen lama memakai nama-nama ini.
abstract final class FutbolColors {
  static Color get canvas => Chalk.board;
  static Color get card => Chalk.boardRaised;
  static Color get elevated => Chalk.boardRaised;
  static Color get border => Chalk.line;
  static Color get emerald => Chalk.green;
  static Color get amber => Chalk.yellow;
  static Color get cyan => Chalk.blue;
  static Color get coral => Chalk.red;
  static Color get rose => Chalk.pink;
  static Color get textPrimary => Chalk.white;
  static Color get textSecondary => Chalk.dim;
}

abstract final class AppTheme {
  static const _darkInk = Color(0xFF1A1D22);
  static const _lightInk = Color(0xFFF5F3EC);

  /// Warna teks/ikon di atas [c]. Tetap (tidak ikut palet), karena [c] bisa
  /// warna apa saja (mis. kepala Beranda dalam warna klub).
  static Color onColor(Color c) =>
      c.computeLuminance() > 0.4 ? _darkInk : _lightInk;

  /// Warna aksen papan untuk [brightness] (putih di gelap, hitam di terang).
  static Color accentFor(Brightness brightness) =>
      ClubPalette.of(brightness).accent;

  /// Tema hitam-putih untuk [brightness]. Sekaligus mengatur [Chalk.palette]
  /// agar widget yang memakai `Chalk.*` ikut berganti.
  static ThemeData board({Brightness brightness = Brightness.dark}) {
    final palette = ClubPalette.of(brightness);
    // Widget tema dibangun lewat `Chalk.*`; palet aktif dikembalikan di akhir
    // agar membuat tema terang dan gelap sekaligus tidak mengubah palet aktif.
    final previous = Chalk.palette;
    Chalk.palette = palette;
    final accent = palette.accent;
    final onAccent = onColor(accent);
    final scheme = ColorScheme(
      brightness: palette.brightness,
      primary: accent,
      onPrimary: onAccent,
      primaryContainer: Color.lerp(Chalk.board, accent, 0.28)!,
      onPrimaryContainer: Chalk.white,
      secondary: Chalk.blue,
      onSecondary: Chalk.boardDeep,
      secondaryContainer: Color.lerp(Chalk.board, Chalk.blue, 0.25)!,
      onSecondaryContainer: Chalk.white,
      tertiary: Chalk.yellow,
      onTertiary: Chalk.boardDeep,
      tertiaryContainer: Color.lerp(Chalk.board, Chalk.yellow, 0.22)!,
      onTertiaryContainer: Chalk.white,
      error: Chalk.red,
      onError: Chalk.boardDeep,
      errorContainer: Color.lerp(Chalk.board, Chalk.red, 0.25)!,
      onErrorContainer: Chalk.white,
      surface: Chalk.board,
      onSurface: Chalk.white,
      onSurfaceVariant: Chalk.dim,
      surfaceContainerLowest: Chalk.boardDeep,
      surfaceContainerLow: Color.lerp(Chalk.board, Chalk.boardRaised, 0.5)!,
      surfaceContainer: Chalk.boardRaised,
      surfaceContainerHigh: Color.lerp(Chalk.boardRaised, Chalk.line, 0.4)!,
      surfaceContainerHighest: Color.lerp(Chalk.boardRaised, Chalk.line, 0.7)!,
      outline: Color.lerp(Chalk.line, Chalk.dim, 0.4)!,
      outlineVariant: Chalk.line,
      inverseSurface: Chalk.white,
      onInverseSurface: Chalk.board,
      inversePrimary: accent,
      shadow: Colors.black,
      scrim: Colors.black,
    );

    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: Fonts.body,
    );
    final t = base.textTheme.apply(
      bodyColor: Chalk.white,
      displayColor: Chalk.white,
    );
    TextStyle? cond(TextStyle? s, double size, FontWeight w) => s?.copyWith(
      fontFamily: Fonts.condensed,
      fontSize: size,
      fontWeight: w,
      height: 1.1,
    );
    final text = t.copyWith(
      displaySmall: cond(t.displaySmall, 40, FontWeight.w700),
      headlineMedium: cond(t.headlineMedium, 32, FontWeight.w700),
      headlineSmall: cond(t.headlineSmall, 28, FontWeight.w700),
      titleLarge: cond(t.titleLarge, 24, FontWeight.w700),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: t.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: t.bodyMedium?.copyWith(fontSize: 15, height: 1.35),
      bodySmall: t.bodySmall?.copyWith(fontSize: 13, color: Chalk.dim),
      labelLarge: t.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    );

    final result = base.copyWith(
      scaffoldBackgroundColor: Chalk.board,
      textTheme: text,
      dividerTheme: DividerThemeData(color: Chalk.line, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: Chalk.board,
        foregroundColor: Chalk.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 26),
      ),
      // Kartu hanya untuk yang benar-benar terangkat (papan laga, panel).
      cardTheme: CardThemeData(
        color: Chalk.boardRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Chalk.boardDeep,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accent.withValues(alpha: 0.22),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? accent : Chalk.dim,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          // Poppins ber-x-height lebih tinggi dari Barlow: 11 pt setara
          // 12 pt Barlow dan tetap muat untuk 5 tab di layar 360 dp.
          (s) => TextStyle(
            fontFamily: Fonts.nav,
            fontSize: 11,
            height: 1.2,
            letterSpacing: 0.1,
            fontWeight:
                s.contains(WidgetState.selected)
                    ? FontWeight.w600
                    : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? Chalk.white : Chalk.dim,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: accent.withValues(alpha: 0.2),
        side: BorderSide(color: Chalk.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        labelStyle: TextStyle(
          fontFamily: Fonts.body,
          color: Chalk.white,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: accent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          textStyle: const TextStyle(
            fontFamily: Fonts.body,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          side: BorderSide(color: Chalk.dim),
          foregroundColor: Chalk.white,
          textStyle: const TextStyle(
            fontFamily: Fonts.body,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: const TextStyle(
            fontFamily: Fonts.body,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          side: BorderSide(color: Chalk.line),
          selectedBackgroundColor: accent.withValues(alpha: 0.2),
          selectedForegroundColor: Chalk.white,
          foregroundColor: Chalk.dim,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: Chalk.white,
        unselectedLabelColor: Chalk.dim,
        indicatorColor: accent,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Chalk.line,
        labelStyle: const TextStyle(
          fontFamily: Fonts.body,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: Fonts.body,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Chalk.boardRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        titleTextStyle: text.titleLarge,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Chalk.white,
        contentTextStyle: TextStyle(
          fontFamily: Fonts.body,
          color: Chalk.boardDeep,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: Color.lerp(accent, Chalk.boardDeep, 0.35),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Chalk.boardDeep,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Chalk.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: Chalk.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: accent, width: 2),
        ),
      ),
      listTileTheme: ListTileThemeData(iconColor: Chalk.dim),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: Chalk.line,
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: Chalk.red,
        textColor: Chalk.boardDeep,
      ),
      popupMenuTheme: PopupMenuThemeData(color: Chalk.boardRaised),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(Chalk.boardRaised),
        ),
      ),
    );
    Chalk.palette = previous;
    return result;
  }

  static ThemeData dark() => board(brightness: Brightness.dark);
  static ThemeData light() => board(brightness: Brightness.light);
}
