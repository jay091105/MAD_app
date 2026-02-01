import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_theme.dart';
import 'config/routes.dart';
import 'services/auth_service.dart';
import 'services/scan_service.dart';
import 'services/theme_service.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  final authService = AuthService();
  final scanService = ScanService();
  final themeService = ThemeService();
  
  // Initialize services
  await authService.checkSession();
  await themeService.init();
  await scanService.init();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => authService),
        ChangeNotifierProvider(create: (_) => scanService),
        ChangeNotifierProvider(create: (_) => themeService),
      ],
      child: const VisiScanApp(),
    ),
  );
}

class VisiScanApp extends StatelessWidget {
  const VisiScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final themeService = context.watch<ThemeService>();
    
    return MaterialApp(
      title: 'VisiScan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeService.themeMode,
      // If authenticated, go directly to dashboard
      initialRoute: authService.isAuthenticated ? Routes.dashboard : Routes.login,
      routes: Routes.routes,
    );
  }
}
