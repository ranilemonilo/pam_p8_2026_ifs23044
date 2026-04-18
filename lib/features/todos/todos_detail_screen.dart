// lib/features/todos/todos_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/route_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/todo_model.dart';
import '../../data/services/todo_repository.dart';
import '../../providers/auth_provider.dart';

class TodosDetailScreen extends StatefulWidget {
  const TodosDetailScreen({super.key, required this.todoId});
  final String todoId;
  @override
  State<TodosDetailScreen> createState() => _TodosDetailScreenState();
}

class _TodosDetailScreenState extends State<TodosDetailScreen> {
  final _repo = TodoRepository();
  TodoModel? _todo;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final token = context.read<AuthProvider>().authToken;
    if (token == null) return;
    final result = await _repo.getTodoById(authToken: token, todoId: widget.todoId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result.success) {
        _todo = result.data;
      } else {
        _error = result.message;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppTheme.errorRose, size: 48),
                      const SizedBox(height: 12),
                      Text(_error!),
                      const SizedBox(height: 16),
                      OutlinedButton(
                          onPressed: _load, child: const Text('Coba lagi')),
                    ],
                  ),
                )
              : _todo == null
                  ? const Center(child: Text('Todo tidak ditemukan'))
                  : _buildDetail(),
    );
  }

  Widget _buildDetail() {
    final todo = _todo!;
    final isDone = todo.isDone;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: todo.urlCover != null && todo.urlCover!.isNotEmpty ? 240 : 140,
          pinned: true,
          backgroundColor: isDone ? AppTheme.successGreen : AppTheme.primaryLight,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => context.pop(),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_rounded, color: Colors.white),
              onPressed: () async {
                await context.push(RouteConstants.todosEdit(todo.id));
                _load();
              },
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: todo.urlCover != null && todo.urlCover!.isNotEmpty
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(todo.urlCover!, fit: BoxFit.cover),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.transparent, Colors.black.withOpacity(0.5)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ],
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDone
                            ? [AppTheme.mint, AppTheme.successGreen]
                            : [AppTheme.lavender, AppTheme.primaryLight],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Center(
                      child: Icon(Icons.task_alt_rounded,
                          color: Colors.white38, size: 80),
                    ),
                  ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Status badge
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDone
                          ? AppTheme.successGreen.withOpacity(0.1)
                          : AppTheme.peach.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isDone ? Icons.check_circle_rounded : Icons.pending_rounded,
                          size: 14,
                          color: isDone ? AppTheme.successGreen : const Color(0xFFB05A30),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isDone ? 'Selesai' : 'Belum Selesai',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDone ? AppTheme.successGreen : const Color(0xFFB05A30),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Text(
                todo.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),

              if (todo.description.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    todo.description,
                    style: const TextStyle(
                        fontSize: 15, color: AppTheme.onSurface, height: 1.6),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              _InfoRow(label: 'Dibuat', value: _formatDate(todo.createdAt)),
              _InfoRow(label: 'Diperbarui', value: _formatDate(todo.updatedAt)),

              const SizedBox(height: 80),
            ]),
          ),
        ),
      ],
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text('$label: ',
              style: const TextStyle(
                  color: AppTheme.onSurfaceMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          Text(value, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
