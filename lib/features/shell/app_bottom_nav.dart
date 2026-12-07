import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/l10n.dart';
import 'main_shell_screen.dart';

/// Bottom Navigation Bar 5 slot: empat tab berlabel dan satu tombol tengah
/// yang menonjol (squircle tanpa label).
///
/// - Tab aktif: ikon solid + warna teks kontras; tab nonaktif: ikon outline
///   + warna redup.
/// - Tidak ada garis batas di atas bar; pemisahnya bayangan lembut.
/// - Padding bawah mengikuti safe area (indikator gestur sistem).
///
/// Warna mengikuti palet klub aktif ([Chalk]), bukan warna tetap, agar
/// serasi dengan papan klub yang dilatih.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.selected,
    required this.onSelected,
    this.inboxBadge = 0,
  });

  final int selected;
  final ValueChanged<int> onSelected;
  final int inboxBadge;

  static const double _barHeight = 64;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final surface = Chalk.boardDeep;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Chalk.palette.isLight ? 0.10 : 0.32,
            ),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom > 0 ? bottom : 8),
        child: SizedBox(
          height: _barHeight,
          child: Row(
            children: [
              _NavItem(
                label: tr('nav.home'),
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
                active: selected == ShellTab.home,
                onTap: () => onSelected(ShellTab.home),
              ),
              _NavItem(
                label: tr('nav.squad'),
                icon: Icons.groups_outlined,
                selectedIcon: Icons.groups_rounded,
                active: selected == ShellTab.squad,
                onTap: () => onSelected(ShellTab.squad),
              ),
              _CenterAction(
                label: tr('nav.fixtures'),
                active: selected == ShellTab.fixtures,
                onTap: () => onSelected(ShellTab.fixtures),
              ),
              _NavItem(
                label: tr('nav.transfer'),
                icon: Icons.swap_horiz_outlined,
                selectedIcon: Icons.swap_horiz_rounded,
                active: selected == ShellTab.transfer,
                onTap: () => onSelected(ShellTab.transfer),
              ),
              _NavItem(
                label: tr('nav.inbox'),
                icon: Icons.inbox_outlined,
                selectedIcon: Icons.inbox_rounded,
                active: selected == ShellTab.inbox,
                badge: inboxBadge,
                onTap: () => onSelected(ShellTab.inbox),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.active,
    required this.onTap,
    this.badge = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool active;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = active ? Chalk.white : Chalk.dim;
    Widget glyph = Icon(active ? selectedIcon : icon, size: 24, color: color);
    if (badge > 0) {
      glyph = Badge(label: Text('$badge'), child: glyph);
    }

    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 36,
          highlightShape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              glyph,
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: Fonts.nav,
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tombol tengah: squircle besar beraksen klub, tanpa label tampak (label
/// hanya untuk pembaca layar). Tetap membuka tab Jadwal.
class _CenterAction extends StatelessWidget {
  const _CenterAction({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fill = Chalk.palette.accent;
    final ink = AppTheme.onColor(fill);

    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        label: label,
        excludeSemantics: true,
        child: Center(
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 54,
              height: 54,
              decoration: ShapeDecoration(
                color: fill,
                shape: ContinuousRectangleBorder(
                  borderRadius: BorderRadius.circular(34),
                  side: BorderSide(
                    color: active ? Chalk.white : Colors.transparent,
                    width: 2,
                  ),
                ),
                shadows: [
                  BoxShadow(
                    color: fill.withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                active
                    ? Icons.calendar_month_rounded
                    : Icons.calendar_month_outlined,
                size: 26,
                color: ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
