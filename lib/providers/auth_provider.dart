// lib/providers/auth_provider.dart

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/api_response_model.dart';
import '../data/models/user_model.dart';
import '../data/services/auth_repository.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository();

  final AuthRepository _repository;

  AuthStatus _status   = AuthStatus.initial;
  UserModel? _user;
  String?    _authToken;
  String?    _refreshToken;
  String?    _errorMessage;

  AuthStatus get status       => _status;
  UserModel? get user         => _user;
  String?    get authToken    => _authToken;
  String?    get errorMessage => _errorMessage;

  bool get isAuthenticated =>
      _authToken != null && _status == AuthStatus.authenticated;

  // ── Init (load saved tokens) ────────────────────────────
  Future<void> init() async {
    _status = AuthStatus.loading;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    _authToken    = prefs.getString('authToken');
    _refreshToken = prefs.getString('refreshToken');
    if (_authToken != null) {
      final ok = await _tryRefreshOrLoadProfile();
      if (!ok) {
        await _clearSession();
        _status = AuthStatus.unauthenticated;
      }
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  // ── Register ────────────────────────────────────────────
  Future<ApiResponse<String>> register({
    required String name,
    required String username,
    required String password,
  }) async {
    _status = AuthStatus.loading;
    notifyListeners();
    final result = await _repository.register(
        name: name, username: username, password: password);
    _status = result.success ? AuthStatus.unauthenticated : AuthStatus.error;
    _errorMessage = result.success ? null : result.message;
    notifyListeners();
    return result;
  }

  // ── Login ───────────────────────────────────────────────
  Future<ApiResponse<Map<String, String>>> login({
    required String username,
    required String password,
  }) async {
    _status = AuthStatus.loading;
    notifyListeners();
    final result = await _repository.login(username: username, password: password);
    if (result.success && result.data != null) {
      _authToken    = result.data!['authToken'];
      _refreshToken = result.data!['refreshToken'];
      await _saveTokens(_authToken!, _refreshToken!);
      await _loadProfile();
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.error;
      _errorMessage = result.message;
    }
    notifyListeners();
    return result;
  }

  // ── Logout ──────────────────────────────────────────────
  Future<void> logout() async {
    if (_authToken != null) {
      await _repository.logout(authToken: _authToken!);
    }
    await _clearSession();
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // ── Load Profile ────────────────────────────────────────
  Future<void> loadProfile() async {
    if (_authToken == null) return;
    await _loadProfile();
    notifyListeners();
  }

  Future<void> _loadProfile() async {
    final result = await _repository.getMe(authToken: _authToken!);
    if (result.success && result.data != null) {
      _user = result.data;
    }
  }

  // ── Update Info ─────────────────────────────────────────
  Future<ApiResponse<void>> updateInfo({
    required String name,
    required String username,
  }) async {
    if (_authToken == null) {
      return const ApiResponse(success: false, message: 'Tidak terautentikasi.');
    }
    final result = await _repository.updateMe(
        authToken: _authToken!, name: name, username: username);
    if (result.success) await _loadProfile();
    notifyListeners();
    return result;
  }

  // ── Update Password ─────────────────────────────────────
  Future<ApiResponse<void>> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_authToken == null) {
      return const ApiResponse(success: false, message: 'Tidak terautentikasi.');
    }
    return await _repository.updatePassword(
        authToken: _authToken!,
        currentPassword: currentPassword,
        newPassword: newPassword);
  }

  // ── Update Photo — Web + Mobile ─────────────────────────
  Future<ApiResponse<void>> updatePhoto({
    File? imageFile,
    Uint8List? imageBytes,
    String? fileName,
  }) async {
    if (_authToken == null) {
      return const ApiResponse(success: false, message: 'Tidak terautentikasi.');
    }
    final result = await _repository.updatePhoto(
      authToken:  _authToken!,
      imageFile:  imageFile,
      imageBytes: imageBytes,
      fileName:   fileName,
    );
    if (result.success) await _loadProfile();
    notifyListeners();
    return result;
  }

  // ── Helpers ─────────────────────────────────────────────
  Future<bool> _tryRefreshOrLoadProfile() async {
    if (_refreshToken == null) return false;
    final refreshResult = await _repository.refreshToken(
        authToken: _authToken!, refreshToken: _refreshToken!);
    if (refreshResult.success && refreshResult.data != null) {
      _authToken    = refreshResult.data!['authToken'];
      _refreshToken = refreshResult.data!['refreshToken'];
      await _saveTokens(_authToken!, _refreshToken!);
    }
    final profileResult = await _repository.getMe(authToken: _authToken!);
    if (profileResult.success && profileResult.data != null) {
      _user   = profileResult.data;
      _status = AuthStatus.authenticated;
      return true;
    }
    return false;
  }

  Future<void> _saveTokens(String auth, String refresh) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('authToken', auth);
    await prefs.setString('refreshToken', refresh);
  }

  Future<void> _clearSession() async {
    _authToken    = null;
    _refreshToken = null;
    _user         = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('authToken');
    await prefs.remove('refreshToken');
  }
}
