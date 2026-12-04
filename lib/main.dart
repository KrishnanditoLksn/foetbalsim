import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/language.dart';
import 'app/rebuild_all.dart';
import 'app/router.dart';
import 'app/theme.dart';
import 'app/theme_mode.dart';
import 'features/start/start_screen.dart';
import 'l10n/l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final language = await LanguageStore.load();
  L10n.current = language;
  final themeMode = await ThemeModeStore.load();
  Chalk.palette = ClubPalette.of(ThemeModeStore.resolve(themeMode));
  runApp(
    ProviderScope(
      overrides: [
        languageProvider.overrideWith((ref) => LanguageController(language)),
        themeModeProvider.overrideWith((ref) => ThemeModeController(themeMode)),
      ],
      child: const FutbolApp(),
    ),
  );
}

class FutbolApp extends ConsumerWidget {
  const FutbolApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider);
    final mode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Futbol',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      // Widget membaca `Chalk.*` langsung (bukan lewat Theme), jadi saat
      // kecerahan berubah (ganti mode atau tema sistem) semua widget
      // dibangun ulang dengan palet baru.
      builder: (context, child) {
        final palette = ClubPalette.of(Theme.of(context).brightness);
        if (Chalk.palette != palette) {
          Chalk.palette = palette;
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => rebuildAllWidgets(),
          );
        }
        return child ?? const SizedBox.shrink();
      },
      // Locale untuk teks bawaan Material (tooltip, dialog tanggal, dll.).
      locale: Locale(language.code),
      supportedLocales: [for (final l in AppLanguage.values) Locale(l.code)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      initialRoute: AppRoutes.start,
      onGenerateRoute: AppRoutes.onGenerateRoute,
      home: const StartScreen(),
    );
  }
}
