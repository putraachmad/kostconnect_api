import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_provider.dart';
import 'screens/auth_screens.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = AuthProvider();
  await auth.init();
  runApp(ChangeNotifierProvider.value(value: auth, child: const KostConnectApp()));
}

class KostConnectApp extends StatelessWidget {
  const KostConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KostConnect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2F5D8C), useMaterial3: true),
      home: Consumer<AuthProvider>(
        builder: (_, auth, __) => auth.isLoggedIn ? const HomeShell() : const LoginScreen(),
      ),
    );
  }
}
