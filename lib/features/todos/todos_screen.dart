// lib/features/todos/todos_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/todo_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';

class TodosScreen extends StatefulWidget {
  const TodosScreen({super.key});
  @override
  State<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends State<TodosScreen> {
  final _searchCtrl    = TextEditingController();
  final _scrollCtrl    = ScrollController();
  bool  _showSearch    = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String? get _token => context.read<AuthProvider>().authToken;

  Future<void> _loadInitial() async {
    if (_token == null) return;
    await context.read<TodoProvider>().loadTodos(authToken: _token!, search: '');
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      final tp = context.read<TodoProvider>();
      if (tp.hasMore && !tp.loadingMore) {
        tp.loadMore(authToken: _token!);
      }
    }
  }

  Future<void> _onSearch(String query) async {
    if (_token == null) return;
    await context.read<TodoProvider>().search(authToken: _token!, query: query);
  }

  Future<void> _deleteTodo(BuildContext context, TodoModel todo) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Todo'),
        content: Text('Yakin ingin menghapus "${todo.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorRose),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final tp     = context.read<TodoProvider>();
    final result = await tp.deleteTodo(authToken: _token!, todoId: todo.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.success ? AppTheme.successGreen : AppTheme.errorRose,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final todos = context.watch<TodoProvider>();

    return Scaffold(
      body: CustomScrollView(
        controller: _scrollCtrl,
        slivers: [
          // ── AppBar ───────────────────────────────────────
          SliverAppBar(
            pinned: true,
            expandedHeight: _showSearch ? 60 : 60,
            backgroundColor: Colors.white,
            elevation: 0,
            title: _showSearch
                ? TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Cari todo...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      hintStyle: TextStyle(color: AppTheme.onSurfaceMuted),
                    ),
                    onChanged: _onSearch,
                  )
                : const Text('Todos 📋'),
            actions: [
              IconButton(
                icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded),
                onPressed: () {
                  setState(() => _showSearch = !_showSearch);
                  if (!_showSearch) {
                    _searchCtrl.clear();
                    _onSearch('');
                  }
                },
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: _FilterBar(
                  current: todos.filter,
                  onChange: todos.setFilter,
                ),
              ),
            ),
          ),

          // ── Body ─────────────────────────────────────────
          if (todos.status == TodoStatus.loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (todos.status == TodoStatus.error)
            SliverFillRemaining(
              child: _ErrorView(
                message: todos.errorMessage ?? 'Gagal memuat',
                onRetry: _loadInitial,
              ),
            )
          else if (todos.todos.isEmpty)
            SliverFillRemaining(child: _EmptyView(filter: todos.filter))
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    if (index == todos.todos.length) {
                      return todos.loadingMore
                          ? const Padding(
                              padding: EdgeInsets.all(20),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : todos.hasMore
                              ? const SizedBox(height: 20)
                              : Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Center(
                                    child: Text(
                                      'Semua todo sudah ditampilkan ✨',
                                      style: TextStyle(
                                          color: AppTheme.onSurfaceMuted,
                                          fontSize: 13),
                                    ),
                                  ),
                                );
                    }
                    final todo = todos.todos[index];
                    return _TodoCard(
                      todo: todo,
                      onTap: () =>
                          context.push(RouteConstants.todosDetail(todo.id)),
                      onEdit: () =>
                          context.push(RouteConstants.todosEdit(todo.id)),
                      onDelete: () => _deleteTodo(context, todo),
                      onToggle: () => context
                          .read<TodoProvider>()
                          .toggleDone(authToken: _token!, todo: todo),
                    );
                  },
                  childCount: todos.todos.length + 1,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RouteConstants.todosAdd),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Todo',
            style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: AppTheme.primaryLight,
      ),
    );
  }
}

// ── Filter Bar ────────────────────────────────────────────────
class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.current, required this.onChange});
  final TodoFilter      current;
  final ValueChanged<TodoFilter> onChange;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<TodoFilter>(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppTheme.surfaceVariant,
        foregroundColor: AppTheme.onSurfaceMuted,
        selectedBackgroundColor: AppTheme.primaryLight.withOpacity(0.85),
        selectedForegroundColor: Colors.white,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      segments: const [
        ButtonSegment(
          value: TodoFilter.all,
          icon: Icon(Icons.list_alt_rounded, size: 16),
          label: Text('Semua', style: TextStyle(fontSize: 13)),
        ),
        ButtonSegment(
          value: TodoFilter.done,
          icon: Icon(Icons.check_circle_outline_rounded, size: 16),
          label: Text('Selesai', style: TextStyle(fontSize: 13)),
        ),
        ButtonSegment(
          value: TodoFilter.undone,
          icon: Icon(Icons.pending_outlined, size: 16),
          label: Text('Belum', style: TextStyle(fontSize: 13)),
        ),
      ],
      selected: {current},
      onSelectionChanged: (s) => onChange(s.first),
    );
  }
}

// ── Todo Card ─────────────────────────────────────────────────
class _TodoCard extends StatelessWidget {
  const _TodoCard({
    required this.todo,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
  });

  final TodoModel    todo;
  final VoidCallback onTap, onEdit, onDelete, onToggle;

  static const _pastelColors = [
    AppTheme.lavender,
    AppTheme.peach,
    AppTheme.mint,
    AppTheme.blush,
    AppTheme.sky,
    AppTheme.lemon,
  ];

  Color get _accent {
    final idx = todo.title.codeUnits.fold(0, (a, b) => a + b) % _pastelColors.length;
    return _pastelColors[idx];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: todo.isDone
              ? AppTheme.successGreen.withOpacity(0.3)
              : _accent.withOpacity(0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _accent.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Color accent bar
              Container(
                width: 4,
                height: 50,
                decoration: BoxDecoration(
                  color: todo.isDone ? AppTheme.successGreen : _accent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),

              // Cover image
              if (todo.urlCover != null && todo.urlCover!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    todo.urlCover!,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              if (todo.urlCover != null && todo.urlCover!.isNotEmpty)
                const SizedBox(width: 12),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            todo.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              decoration:
                                  todo.isDone ? TextDecoration.lineThrough : null,
                              color: todo.isDone
                                  ? AppTheme.onSurfaceMuted
                                  : AppTheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Done badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: todo.isDone
                                ? AppTheme.successGreen.withOpacity(0.1)
                                : _accent.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            todo.isDone ? '✓ Selesai' : '○ Belum',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: todo.isDone
                                  ? AppTheme.successGreen
                                  : AppTheme.onSurfaceMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (todo.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        todo.description,
                        style: const TextStyle(
                            fontSize: 13, color: AppTheme.onSurfaceMuted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),

              // Actions
              Column(
                children: [
                  GestureDetector(
                    onTap: onToggle,
                    child: Icon(
                      todo.isDone
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: todo.isDone
                          ? AppTheme.successGreen
                          : AppTheme.onSurfaceMuted,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded,
                        color: AppTheme.onSurfaceMuted, size: 20),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Row(children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ]),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 18, color: AppTheme.errorRose),
                          SizedBox(width: 8),
                          Text('Hapus',
                              style: TextStyle(color: AppTheme.errorRose)),
                        ]),
                      ),
                    ],
                    onSelected: (v) {
                      if (v == 'edit') onEdit();
                      if (v == 'delete') onDelete();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Empty / Error Views ───────────────────────────────────────
class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.filter});
  final TodoFilter filter;

  @override
  Widget build(BuildContext context) {
    final emoji = filter == TodoFilter.done
        ? '🎉'
        : filter == TodoFilter.undone
            ? '✅'
            : '🌸';
    final msg = filter == TodoFilter.done
        ? 'Belum ada todo yang selesai'
        : filter == TodoFilter.undone
            ? 'Semua todo sudah selesai!'
            : 'Belum ada todo. Yuk mulai!';

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(msg,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 16)),
          const SizedBox(height: 8),
          if (filter == TodoFilter.all)
            ElevatedButton.icon(
              onPressed: () => context.push(RouteConstants.todosAdd),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Todo'),
            ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String        message;
  final VoidCallback  onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 56, color: AppTheme.errorRose),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.errorRose)),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}
