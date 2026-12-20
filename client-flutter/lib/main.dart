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

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  static const String _expiredMessage =
      'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  @override
  void initState() {
    super.initState();
    Session.unauthorizedTick.addListener(_onSessionExpired);
  }

  @override
  void dispose() {
    Session.unauthorizedTick.removeListener(_onSessionExpired);
    super.dispose();
  }

  void _onSessionExpired() {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginScreen(initialError: _expiredMessage),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Sào La - Trung tâm ngoại ngữ',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Session.isLoggedIn
          ? const HomeShell()
          : LoginScreen(
              initialError: Session.sessionExpired ? _expiredMessage : null,
            ),
    );
  }
}
