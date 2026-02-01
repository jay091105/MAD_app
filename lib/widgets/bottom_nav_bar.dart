import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../config/routes.dart';

class BottomNavBar extends StatelessWidget {
  const BottomNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String? currentRoute = ModalRoute.of(context)?.settings.name;

    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: isDark ? AppTheme.darkBorder : AppTheme.borderColor,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(context, Icons.grid_view_rounded, Routes.dashboard, currentRoute == Routes.dashboard),
            _buildNavItem(context, Icons.folder_copy_rounded, Routes.saved, currentRoute == Routes.saved),
            _buildScanButton(context),
            _buildNavItem(context, Icons.search_rounded, Routes.search, currentRoute == Routes.search),
            _buildNavItem(context, Icons.person_rounded, Routes.profile, currentRoute == Routes.profile),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, IconData icon, String route, bool isSelected) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    return IconButton(
      onPressed: () {
        if (!isSelected) {
          Navigator.pushNamedAndRemoveUntil(context, route, (r) => r.isFirst);
        }
      },
      icon: Icon(
        icon,
        size: 24,
        color: isSelected 
          ? AppTheme.primaryEmerald 
          : (isDark ? AppTheme.darkTextSecondary : AppTheme.textSecondary),
      ),
    );
  }

  Widget _buildScanButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, Routes.upload),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.primaryEmerald,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryEmerald.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(
          Icons.document_scanner_rounded,
          color: Colors.white,
          size: 28,
        ),
      ),
    );
  }
}
