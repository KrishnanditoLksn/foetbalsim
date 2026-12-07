import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import 'language.dart';
import 'theme.dart';

/// Mode tema yang dipilih pemain: ikut sistem, terang, atau gelap.
/// Nilai awal di-override di `main()` dengan hasil [ThemeModeStore.load].
final themeModeProvider = StateNotifierProvider<ThemeModeController, ThemeMode>(
  (ref) => ThemeModeController(ThemeMode.system),
);

class ThemeModeController extends StateNotifier<ThemeMode> {
  ThemeModeController(super.initial);

  Future<void> set(ThemeMode mode) async {
    if (mode == state) return;
    state = mode;
    await ThemeModeStore.save(mode);
  }
}

abstract final class ThemeModeStore {
  static Future<ThemeMode> load() async {
    final saved = (await LanguageStore.readAll())['themeMode'];
    return ThemeMode.values.where((m) => m.name == saved).firstOrNull ??
        ThemeMode.system;
  }

  static Future<void> save(ThemeMode mode) =>
      LanguageStore.saveKey('themeMode', mode.name);

  /// Kecerahan nyata untuk [mode] (sistem → kecerahan perangkat).
  static Brightness resolve(ThemeMode mode) => switch (mode) {
    ThemeMode.light => Brightness.light,
    ThemeMode.dark => Brightness.dark,
    ThemeMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
  };
}

/// Tombol pemilih tema (Sistem / Terang / Gelap).
class ThemeModeButton extends ConsumerWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(themeModeProvider);
    final icon = switch (current) {
      ThemeMode.light => Icons.light_mode_outlined,
      ThemeMode.dark => Icons.dark_mode_outlined,
      ThemeMode.system => Icons.brightness_auto_outlined,
    };
    return PopupMenuButton<ThemeMode>(
      tooltip: tr('common.theme'),
      initialValue: current,
      onSelected: (m) => ref.read(themeModeProvider.notifier).set(m),
      itemBuilder:
          (_) => [
            for (final m in ThemeMode.values)
              CheckedPopupMenuItem(
                value: m,
                checked: m == current,
                child: Text(tr('theme.${m.name}')),
              ),
          ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Icon(icon, size: 22, color: Chalk.white),
      ),
    );
  }
}
