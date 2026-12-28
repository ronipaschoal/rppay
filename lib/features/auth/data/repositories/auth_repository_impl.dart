import '../../domain/entities/auth_failure.dart';
import '../../domain/entities/auth_session_entity.dart';
import '../../domain/entities/auth_user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_data_source.dart';
import '../datasources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  AuthRepositoryImpl({AuthRemoteDataSource? remote, AuthLocalDataSource? local})
    : _remote = remote ?? AuthRemoteDataSource(),
      _local = local ?? AuthLocalDataSource();

  @override
  Future<AuthSessionEntity?> getStoredSession() => _local.read();

  @override
  Future<AuthSessionEntity> login({
    required String email,
    required String password,
  }) async {
    final session = await _remote.login(email: email, password: password);
    await _local.write(session);
    return session;
  }

  @override
  Future<AuthSessionEntity> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final session = await _remote.register(
      name: name,
      email: email,
      password: password,
    );
    await _local.write(session);
    return session;
  }

  @override
  Future<AuthUserEntity> fetchCurrentUser() async {
    final session = await _local.read();
    if (session == null) {
      throw const AuthFailure(AuthFailureType.unauthorized, 'Não autenticado');
    }
    try {
      final user = await _remote.me(session.token);
      await _local.write(session.copyWithUser(user));
      return user;
    } on AuthFailure catch (e) {
      if (e.type == AuthFailureType.unauthorized) await _local.clear();
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    final session = await _local.read();
    // Apaga primeiro: mesmo sem internet o usuário sai da conta.
    await _local.clear();
    if (session == null) return;
    try {
      await _remote.logout(session.token);
    } catch (_) {
      // O token continua valendo na API até expirar; não há o que fazer.
    }
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    final session = await _local.read();
    if (session == null) {
      throw const AuthFailure(AuthFailureType.unauthorized, 'Não autenticado');
    }
    try {
      await _remote.deleteAccount(session.token, password: password);
    } on AuthFailure catch (e) {
      if (e.type == AuthFailureType.unauthorized) await _local.clear();
      rethrow;
    }
    // A conta não existe mais: nenhuma sessão dela vale.
    await _local.clear();
  }

  @override
  Future<void> clearSession() => _local.clear();
}
