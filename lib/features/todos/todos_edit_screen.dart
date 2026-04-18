// lib/features/todos/todos_edit_screen.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/todo_model.dart';
import '../../data/services/todo_repository.dart';
import '../../providers/auth_provider.dart';
import '../../providers/todo_provider.dart';
import '../../shared/widgets/app_snackbar.dart';

class TodosEditScreen extends StatefulWidget {
  const TodosEditScreen({super.key, required this.todoId});
  final String todoId;
  @override
  State<TodosEditScreen> createState() => _TodosEditScreenState();
}

class _TodosEditScreenState extends State<TodosEditScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl  = TextEditingController();
  final _repo      = TodoRepository();
  final _picker    = ImagePicker();

  TodoModel? _todo;
  bool       _isDone    = false;
  bool       _loading   = true;
  bool       _saving    = false;
  bool       _uploading = false;

  // Image picked
  File?      _imageFile;    // mobile
  Uint8List? _imageBytes;   // web
  String?    _imageFileName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  String? get _token => context.read<AuthProvider>().authToken;

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await _repo.getTodoById(authToken: _token!, todoId: widget.todoId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result.success && result.data != null) {
        _todo = result.data;
        _titleCtrl.text = _todo!.title;
        _descCtrl.text  = _todo!.description;
        _isDone         = _todo!.isDone;
      }
    });
  }

  Future<void> _pickImage() async {
    final picked = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    if (kIsWeb) {
      final bytes = await picked.readAsBytes();
      setState(() { _imageBytes = bytes; _imageFileName = picked.name; });
    } else {
      setState(() { _imageFile = File(picked.path); });
    }
  }

  Future<void> _uploadCover() async {
    if (_imageFile == null && _imageBytes == null) return;
    setState(() => _uploading = true);
    final result = await context.read<TodoProvider>().updateCover(
          authToken:  _token!,
          todoId:     widget.todoId,
          imageFile:  _imageFile,
          imageBytes: _imageBytes,
          fileName:   _imageFileName,
        );
    if (!mounted) return;
    setState(() => _uploading = false);
    AppSnackbar.show(context, result.message,
        isSuccess: result.success, isError: !result.success);
    if (result.success) { _imageFile = null; _imageBytes = null; }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final result = await context.read<TodoProvider>().updateTodo(
          authToken:   _token!,
          todoId:      widget.todoId,
          title:       _titleCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          isDone:      _isDone,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    AppSnackbar.show(context, result.message,
        isSuccess: result.success, isError: !result.success);
    if (result.success) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_todo == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Todo')),
        body: const Center(child: Text('Todo tidak ditemukan')),
      );
    }

    Widget coverPreview;
    if (_imageBytes != null) {
      coverPreview = Image.memory(_imageBytes!, fit: BoxFit.cover);
    } else if (_imageFile != null) {
      coverPreview = Image.file(_imageFile!, fit: BoxFit.cover);
    } else if (_todo!.urlCover != null && _todo!.urlCover!.isNotEmpty) {
      coverPreview = Image.network(_todo!.urlCover!, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_rounded, size: 48));
    } else {
      coverPreview = Container(
        color: AppTheme.surfaceVariant,
        child: const Center(
          child: Icon(Icons.image_outlined, size: 48, color: AppTheme.onSurfaceMuted),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        title: const Text('Edit Todo'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cover Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.sky.withOpacity(0.2),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Cover Todo',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(height: 160, child: coverPreview),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.photo_library_rounded, size: 18),
                            label: const Text('Pilih Gambar'),
                          ),
                        ),
                        if (_imageFile != null || _imageBytes != null) ...[
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _uploading ? null : _uploadCover,
                              icon: _uploading
                                  ? const SizedBox(
                                      width: 16, height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.upload_rounded, size: 18),
                              label: Text(_uploading ? 'Upload...' : 'Upload Cover'),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.sky),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Form Section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.lavender.withOpacity(0.15),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _titleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Judul Todo',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Judul wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descCtrl,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi',
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(bottom: 60),
                          child: Icon(Icons.notes_rounded),
                        ),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // isDone Toggle
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      decoration: BoxDecoration(
                        color: _isDone
                            ? AppTheme.successGreen.withOpacity(0.08)
                            : AppTheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _isDone
                              ? AppTheme.successGreen.withOpacity(0.4)
                              : Colors.transparent,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isDone ? Icons.check_circle_rounded : Icons.pending_outlined,
                            color: _isDone ? AppTheme.successGreen : AppTheme.onSurfaceMuted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _isDone ? 'Todo sudah selesai ✓' : 'Tandai sebagai selesai',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: _isDone
                                    ? AppTheme.successGreen
                                    : AppTheme.onSurface,
                              ),
                            ),
                          ),
                          Switch(
                            value: _isDone,
                            onChanged: (v) => setState(() => _isDone = v),
                            activeColor: AppTheme.successGreen,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18, height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.save_rounded, size: 20),
                        label: Text(_saving ? 'Menyimpan...' : 'Simpan Perubahan'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
