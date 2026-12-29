import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'services/storage_service.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  final api = ApiService();
  final appState = AppState(storage: storage, api: api)..initialize();

  runApp(
    ChangeNotifierProvider.value(
      value: appState,
      child: const SocialEngageApp(),
    ),
  );
}

class SocialEngageApp extends StatelessWidget {
  const SocialEngageApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp(
      title: 'Social Engage AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: state.themeMode,
      home: state.isInitializing
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : state.isAuthenticated
              ? const HomeShell()
              : const LoginScreen(),
    );
  }
}
