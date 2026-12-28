import '../../../../core/network/api_client.dart';
import '../../domain/entities/auth_failure.dart';
import '../models/auth_session_model.dart';
import '../models/auth_user_model.dart';

/// Rotas `/auth/*` da `rppay_api`. Erros viram [AuthFailure].
class AuthRemoteDataSource {
  final ApiClient _api;

  AuthRemoteDataSource({ApiClient? api}) : _api = api ?? ApiClient();

  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _call(
      () => _api.post(
        '/auth/login',
        body: {'email': email, 'password': password},
      ),
    );
    return _parse(response, 200, AuthSessionModel.fromJson);
  }

  Future<AuthSessionModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _call(
      () => _api.post(
        '/auth/register',
        body: {'name': name, 'email': email, 'password': password},
      ),
    );
    return _parse(response, 201, AuthSessionModel.fromJson);
  }

  Future<AuthUserModel> me(String token) async {
    final response = await _call(() => _api.get('/auth/me', token: token));
    return _parse(response, 200, (body) {
      final user = body['user'];
      if (user is! Map<String, dynamic>) {
        throw const FormatException('Usuário inválido');
      }
      return AuthUserModel.fromJson(user);
    });
  }

  /// `DELETE /auth/me`: exclui a conta e todos os dados dela na API (204).
  /// Senha errada → [AuthFailureType.wrongPassword]; bloqueio → 429.
  Future<void> deleteAccount(String token, {required String password}) async {
    final response = await _call(
      () => _api.delete('/auth/me', token: token, body: {'password': password}),
    );
    if (response.statusCode != 204) throw _failure(response);
  }

  /// A API sempre responde 204; falhas de rede sobem como [AuthFailure].
  Future<void> logout(String token) =>
      _call(() => _api.post('/auth/logout', token: token));

  Future<ApiResponse> _call(Future<ApiResponse> Function() request) async {
    try {
      return await request();
    } on ApiException catch (e) {
      throw AuthFailure(AuthFailureType.network, e.message);
    }
  }

  /// Converte o corpo com [fromJson] se o status for [expected]; senão lança
  /// a falha correspondente ao status.
  T _parse<T>(
    ApiResponse response,
    int expected,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (response.statusCode == expected) {
      try {
        return fromJson(response.body);
      } on FormatException {
        throw const AuthFailure(
          AuthFailureType.server,
          'Resposta inesperada do servidor',
        );
      }
    }
    throw _failure(response);
  }

  static AuthFailure _failure(ApiResponse response) {
    final type = switch (response.statusCode) {
      401 => AuthFailureType.unauthorized,
      403 => AuthFailureType.wrongPassword,
      409 => AuthFailureType.emailTaken,
      422 => AuthFailureType.invalidInput,
      429 => AuthFailureType.tooManyRequests,
      _ => AuthFailureType.server,
    };
    final error = response.body['error'];
    final fields = response.body['fields'];
    return AuthFailure(
      type,
      error is String && error.isNotEmpty
          ? error
          : 'Erro ${response.statusCode} no servidor',
      fields: {
        if (fields is Map)
          for (final MapEntry(:key, :value) in fields.entries)
            if (key is String && value is String) key: value,
      },
    );
  }
}
