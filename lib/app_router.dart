// lib/app_router.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/constants/route_constants.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/home/home_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/todos/todos_add_screen.dart';
import 'features/todos/todos_detail_screen.dart';
import 'features/todos/todos_edit_screen.dart';
import 'features/todos/todos_screen.dart';
import 'providers/auth_provider.dart';
import 'shared/shell_scaffold.dart';

GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: RouteConstants.login,
    refreshListenable: authProvider,
    redirect: (context, state) {
      final isAuth = authProvider.isAuthenticated;
      final loc    = state.uri.toString();

      final isAuthPage = loc == RouteConstants.login || loc == RouteConstants.register;

      if (authProvider.status == AuthStatus.initial ||
          authProvider.status == AuthStatus.loading) {
        return null;
      }
      if (!isAuth && !isAuthPage) return RouteConstants.login;
      if (isAuth && isAuthPage)   return RouteConstants.home;
      return null;
    },
    routes: [
      // Auth routes
      GoRoute(
        path: RouteConstants.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteConstants.register,
        builder: (_, __) => const RegisterScreen(),
      ),

      // Shell (bottom nav)
      ShellRoute(
        builder: (context, state, child) => ShellScaffold(child: child),
        routes: [
          GoRoute(
            path: RouteConstants.home,
            builder: (_, __) => const HomeScreen(),
          ),
          GoRoute(
            path: RouteConstants.todos,
            builder: (_, __) => const TodosScreen(),
          ),
          GoRoute(
            path: RouteConstants.profile,
            builder: (_, __) => const ProfileScreen(),
          ),
        ],
      ),

      // Standalone routes (no bottom nav)
      GoRoute(
        path: RouteConstants.todosAdd,
        builder: (_, __) => const TodosAddScreen(),
      ),
      GoRoute(
        path: '/todos/:id',
        builder: (_, state) => TodosDetailScreen(
          todoId: state.pathParameters['id']!,
        ),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (_, state) => TodosEditScreen(
              todoId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),
    ],
  );
}
