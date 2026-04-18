// lib/main.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/todo_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authProvider  = AuthProvider();
  final themeProvider = ThemeProvider();

  // Init theme and auth in parallel
  await Future.wait([
    themeProvider.init(),
    authProvider.init(),
  ]);

  runApp(MyApp(authProvider: authProvider, themeProvider: themeProvider));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.authProvider,
    required this.themeProvider,
  });

  final AuthProvider  authProvider;
  final ThemeProvider themeProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => TodoProvider()),
      ],
      builder: (context, _) {
        final auth  = context.watch<AuthProvider>();
        final theme = context.watch<ThemeProvider>();
        final router = createRouter(auth);

        return MaterialApp.router(
          title: 'Delcom Todos',
          debugShowCheckedModeBanner: false,
          theme:      AppTheme.light,
          darkTheme:  AppTheme.dark,
          themeMode:  theme.themeMode,
          routerConfig: router,
        );
      },
    );
  }
}
