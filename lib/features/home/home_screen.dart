// lib/features/home/home_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';
import '../../providers/theme_provider.dart';
import '../../data/models/todo_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final auth = context.read<AuthProvider>();
    if (auth.authToken == null) return;
    await context.read<TodoProvider>().loadTodos(
          authToken: auth.authToken!,
          search: '',
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth       = context.watch<AuthProvider>();
    final todos      = context.watch<TodoProvider>();
    final themeP     = context.watch<ThemeProvider>();
    final user       = auth.user;
    final total      = todos.totalCount;
    final done       = todos.doneCount;
    final undone     = todos.undoneCount;
    final ratio      = todos.doneRatio;
    final pct        = (ratio * 100).toStringAsFixed(0);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppTheme.primaryLight,
        child: CustomScrollView(
          slivers: [
            // ── AppBar ─────────────────────────────────────
            SliverAppBar(
              expandedHeight: 160,
              floating: false,
              pinned: true,
              backgroundColor: Colors.transparent,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFD4B8E0), Color(0xFFB8D8F0)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              'Hai, ${user?.name.split(' ').first ?? 'Kamu'} 👋',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Yuk selesaikan tugas hari ini!',
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.85), fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          // Theme toggle
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.25),
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: Icon(
                                themeP.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                                color: Colors.white,
                              ),
                              onPressed: themeP.toggleTheme,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Avatar
                          GestureDetector(
                            onTap: () => context.go(RouteConstants.profile),
                            child: CircleAvatar(
                              radius: 22,
                              backgroundColor: Colors.white.withOpacity(0.3),
                              backgroundImage: (user?.urlPhoto != null &&
                                      user!.urlPhoto!.isNotEmpty)
                                  ? NetworkImage(user.urlPhoto!)
                                  : null,
                              child: (user?.urlPhoto == null || user!.urlPhoto!.isEmpty)
                                  ? const Icon(Icons.person_rounded,
                                      color: Colors.white, size: 24)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // ── Progress Card ───────────────────────
                  _ProgressCard(
                    total: total,
                    done: done,
                    undone: undone,
                    ratio: ratio,
                    pct: pct,
                    isLoading: todos.status == TodoStatus.loading,
                  ),
                  const SizedBox(height: 20),

                  // ── Recent Todos ────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Todo Terbaru',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      TextButton(
                        onPressed: () => context.go(RouteConstants.todos),
                        child: const Text('Lihat semua'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (todos.status == TodoStatus.loading)
                    const Center(
                        child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ))
                  else if (todos.status == TodoStatus.error)
                    _ErrorCard(message: todos.errorMessage ?? 'Gagal memuat')
                  else if (todos.todos.isEmpty)
                    _EmptyCard(onAdd: () => context.go(RouteConstants.todosAdd))
                  else
                    ...todos.todos
                        .take(5)
                        .map((t) => _RecentTodoTile(todo: t))
                        .toList(),

                  const SizedBox(height: 80),
                ]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go(RouteConstants.todosAdd),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

// ── Progress Card ─────────────────────────────────────────────
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.total,
    required this.done,
    required this.undone,
    required this.ratio,
    required this.pct,
    required this.isLoading,
  });

  final int    total, done, undone;
  final double ratio;
  final String pct;
  final bool   isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.lavender.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.lavender.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bar_chart_rounded,
                    color: AppTheme.primaryDark, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Progres Todo',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.mint.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$pct%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF3A7D68),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── LinearProgressIndicator ─────────────────────
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: isLoading ? null : ratio,
              backgroundColor: const Color(0xFFEDE8F5),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.successGreen),
              minHeight: 12,
            ),
          ),
          const SizedBox(height: 20),

          // ── Stats Row ───────────────────────────────────
          Row(
            children: [
              _StatPill(
                label: 'Total',
                count: total,
                color: AppTheme.lavender,
                icon: Icons.list_alt_rounded,
              ),
              const SizedBox(width: 10),
              _StatPill(
                label: 'Selesai',
                count: done,
                color: AppTheme.mint,
                icon: Icons.check_circle_rounded,
              ),
              const SizedBox(width: 10),
              _StatPill(
                label: 'Belum',
                count: undone,
                color: AppTheme.blush,
                icon: Icons.radio_button_unchecked_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  final String   label;
  final int      count;
  final Color    color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, color: color.withOpacity(0.8), size: 20),
            const SizedBox(height: 6),
            Text(
              count.toString(),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
            Text(label,
                style: TextStyle(fontSize: 11, color: AppTheme.onSurfaceMuted)),
          ],
        ),
      ),
    );
  }
}

// ── Recent Todo Tile ──────────────────────────────────────────
class _RecentTodoTile extends StatelessWidget {
  const _RecentTodoTile({required this.todo});
  final TodoModel todo;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: todo.isDone
              ? AppTheme.successGreen.withOpacity(0.4)
              : AppTheme.lavender.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: todo.isDone
                  ? AppTheme.successGreen.withOpacity(0.15)
                  : AppTheme.lavender.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              todo.isDone
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: todo.isDone ? AppTheme.successGreen : AppTheme.lavender,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  todo.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    decoration: todo.isDone ? TextDecoration.lineThrough : null,
                    color: todo.isDone ? AppTheme.onSurfaceMuted : AppTheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (todo.description.isNotEmpty)
                  Text(
                    todo.description,
                    style: TextStyle(
                        fontSize: 12, color: AppTheme.onSurfaceMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: todo.isDone
                  ? AppTheme.successGreen.withOpacity(0.12)
                  : AppTheme.peach.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              todo.isDone ? 'Selesai' : 'Belum',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: todo.isDone ? AppTheme.successGreen : const Color(0xFFB05A30),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty / Error ─────────────────────────────────────────────
class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppTheme.surfaceVariant,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Text('🌸', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          const Text('Belum ada todo',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('Tambahkan todo pertama kamu!',
              style: TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 13)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Tambah Todo'),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.errorRose.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.errorRose.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.errorRose),
          const SizedBox(width: 12),
          Expanded(
              child: Text(message,
                  style: const TextStyle(color: AppTheme.errorRose, fontSize: 13))),
        ],
      ),
    );
  }
}
