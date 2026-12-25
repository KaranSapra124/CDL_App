import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'core/app_state.dart';
import 'core/portal_repository.dart';
import 'core/theme.dart';
import 'screens/app_scope.dart';
import 'screens/app_shell.dart';
import 'screens/login_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = await ApiClient.create();
  runApp(AppScope(state: AppState(repo: PortalRepository(api)), child: const CreditSaarApp()));
}

class CreditSaarApp extends StatelessWidget {
  const CreditSaarApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return MaterialApp(
      title: 'Credit Saar',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: switch (s.screen) {
        AppScreen.welcome => const WelcomeScreen(),
        AppScreen.login => const LoginScreen(),
        AppScreen.profile => const ProfileSetupScreen(),
        AppScreen.app => const AppShell(),
      },
    );
  }
}
