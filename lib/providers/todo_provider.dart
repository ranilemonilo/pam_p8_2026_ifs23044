// lib/providers/todo_provider.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import '../data/models/api_response_model.dart';
import '../data/models/todo_model.dart';
import '../data/services/todo_repository.dart';

enum TodoStatus   { initial, loading, success, error }
enum TodoFilter   { all, done, undone }

class TodoProvider extends ChangeNotifier {
  TodoProvider({TodoRepository? repository})
      : _repository = repository ?? TodoRepository();

  final TodoRepository _repository;

  // ── State ───────────────────────────────────────────────
  TodoStatus   _status       = TodoStatus.initial;
  TodoFilter   _filter       = TodoFilter.all;
  List<TodoModel> _todos     = [];
  String       _searchQuery  = '';
  String?      _errorMessage;

  // Pagination
  int  _currentPage  = 1;
  bool _hasMore      = true;
  bool _loadingMore  = false;
  static const int _perPage = 10;

  // ── Getters ─────────────────────────────────────────────
  TodoStatus get status       => _status;
  TodoFilter get filter       => _filter;
  String?    get errorMessage => _errorMessage;
  bool       get hasMore      => _hasMore;
  bool       get loadingMore  => _loadingMore;

  List<TodoModel> get todos {
    List<TodoModel> result = List.from(_todos);
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((t) =>
          t.title.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q)).toList();
    }
    switch (_filter) {
      case TodoFilter.done:
        return result.where((t) => t.isDone).toList();
      case TodoFilter.undone:
        return result.where((t) => !t.isDone).toList();
      case TodoFilter.all:
        return result;
    }
  }

  // Stats
  int get totalCount    => _todos.length;
  int get doneCount     => _todos.where((t) => t.isDone).length;
  int get undoneCount   => _todos.where((t) => !t.isDone).length;
  double get doneRatio  => totalCount == 0 ? 0.0 : doneCount / totalCount;

  // ── Load Todos (initial / reset) ────────────────────────
  Future<void> loadTodos({
    required String authToken,
    String? search,
  }) async {
    _status      = TodoStatus.loading;
    _currentPage = 1;
    _hasMore     = true;
    _todos       = [];
    if (search != null) _searchQuery = search;
    notifyListeners();

    final result = await _repository.getTodos(
        authToken: authToken, search: _searchQuery, page: 1, perPage: _perPage);
    if (result.success && result.data != null) {
      _todos  = result.data!;
      _hasMore = result.data!.length == _perPage;
      _status  = TodoStatus.success;
    } else {
      _status       = TodoStatus.error;
      _errorMessage = result.message;
    }
    notifyListeners();
  }

  // ── Load More (pagination) ───────────────────────────────
  Future<void> loadMore({required String authToken}) async {
    if (!_hasMore || _loadingMore) return;
    _loadingMore = true;
    notifyListeners();

    final nextPage = _currentPage + 1;
    final result   = await _repository.getTodos(
        authToken: authToken, search: _searchQuery, page: nextPage, perPage: _perPage);
    if (result.success && result.data != null) {
      _todos.addAll(result.data!);
      _currentPage = nextPage;
      _hasMore     = result.data!.length == _perPage;
    }
    _loadingMore = false;
    notifyListeners();
  }

  // ── Search ───────────────────────────────────────────────
  Future<void> search({required String authToken, required String query}) async {
    _searchQuery = query;
    await loadTodos(authToken: authToken, search: query);
  }

  // ── Filter ───────────────────────────────────────────────
  void setFilter(TodoFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  // ── Create ───────────────────────────────────────────────
  Future<ApiResponse<String>> createTodo({
    required String authToken,
    required String title,
    required String description,
  }) async {
    final result = await _repository.createTodo(
        authToken: authToken, title: title, description: description);
    if (result.success) await loadTodos(authToken: authToken);
    return result;
  }

  // ── Update ───────────────────────────────────────────────
  Future<ApiResponse<void>> updateTodo({
    required String authToken,
    required String todoId,
    required String title,
    required String description,
    required bool isDone,
  }) async {
    final result = await _repository.updateTodo(
        authToken: authToken,
        todoId: todoId,
        title: title,
        description: description,
        isDone: isDone);
    if (result.success) await loadTodos(authToken: authToken);
    return result;
  }

  // ── Update Cover ─────────────────────────────────────────
  Future<ApiResponse<void>> updateCover({
    required String authToken,
    required String todoId,
    File? imageFile,
    Uint8List? imageBytes,
    String? fileName,
  }) async {
    return await _repository.updateCover(
      authToken:  authToken,
      todoId:     todoId,
      imageFile:  imageFile,
      imageBytes: imageBytes,
      fileName:   fileName,
    );
  }

  // ── Delete ───────────────────────────────────────────────
  Future<ApiResponse<void>> deleteTodo({
    required String authToken,
    required String todoId,
  }) async {
    final result = await _repository.deleteTodo(authToken: authToken, todoId: todoId);
    if (result.success) {
      _todos.removeWhere((t) => t.id == todoId);
      notifyListeners();
    }
    return result;
  }

  // ── Toggle isDone (optimistic) ───────────────────────────
  Future<void> toggleDone({
    required String authToken,
    required TodoModel todo,
  }) async {
    final idx = _todos.indexWhere((t) => t.id == todo.id);
    if (idx == -1) return;
    final updated = todo.copyWith(isDone: !todo.isDone);
    _todos[idx] = updated;
    notifyListeners();
    await _repository.updateTodo(
      authToken:   authToken,
      todoId:      todo.id,
      title:       todo.title,
      description: todo.description,
      isDone:      updated.isDone,
    );
  }
}
