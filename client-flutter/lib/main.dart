import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Session.load();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sào La - Trung tâm ngoại ngữ',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Session.isLoggedIn ? const HomeShell() : const LoginScreen(),
    );
  }
}
