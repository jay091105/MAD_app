import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../config/routes.dart';

class BottomNavBar extends StatelessWidget {
  const BottomNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String? cur = ModalRoute.of(context)?.settings.name;
    final bg = isDark ? AppTheme.darkSurface : AppTheme.surfaceColor;
    final border = isDark ? AppTheme.darkBorder : AppTheme.borderColor;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(icon: Icons.grid_view_rounded,      route: Routes.dashboard, current: cur),
              _NavItem(icon: Icons.folder_copy_rounded,    route: Routes.saved,     current: cur),
              _ScanFab(),
              _NavItem(icon: Icons.search_rounded,         route: Routes.search,    current: cur),
              _NavItem(icon: Icons.person_outline_rounded, route: Routes.profile,   current: cur),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.route, required this.current});
  final IconData icon;
  final String route;
  final String? current;

  @override
  Widget build(BuildContext context) {
    final bool selected = current == route;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    const Color activeColor = AppTheme.primaryEmerald;
    final Color inactiveColor = isDark ? AppTheme.darkTextSecondary : AppTheme.textSecondary;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (!selected) Navigator.pushNamedAndRemoveUntil(context, route, (r) => r.isFirst);
        },
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? AppTheme.primaryEmerald.withValues(alpha: 0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 22, color: selected ? activeColor : inactiveColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanFab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: GestureDetector(
          onTap: () => Navigator.pushNamed(context, Routes.upload),
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryEmerald,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryEmerald.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.document_scanner_rounded, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}
