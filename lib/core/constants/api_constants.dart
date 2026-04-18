// lib/core/constants/api_constants.dart

class ApiConstants {
  ApiConstants._();

  static const String baseUrl =
      'https://pam-2026-p5-ifs18005-be.delcom.org:8080';

  static const String authRegister = '/auth/register';
  static const String authLogin    = '/auth/login';
  static const String authLogout   = '/auth/logout';
  static const String authRefresh  = '/auth/refresh-token';

  static const String usersMe         = '/users/me';
  static const String usersMePassword = '/users/me/password';
  static const String usersMePhoto    = '/users/me/photo';

  static const String todos = '/todos';
  static String todoById(String id)  => '/todos/$id';
  static String todoCover(String id) => '/todos/$id/cover';
  static String todosEdit(String id) => '/todos/$id/edit';
  static String todosDetail(String id) => '/todos/$id';
}
