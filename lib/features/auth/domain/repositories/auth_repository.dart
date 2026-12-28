import '../entities/auth_session_entity.dart';
import '../entities/auth_user_entity.dart';

/// Contas do app. Os métodos que falam com a API lançam `AuthFailure`.
abstract class AuthRepository {
  /// Sessão salva no aparelho (mesmo vencida), ou `null` se não houver.
  Future<AuthSessionEntity?> getStoredSession();

  /// Entra e salva a sessão no aparelho.
  Future<AuthSessionEntity> login({
    required String email,
    required String password,
  });

  /// Cria a conta já entrando nela, e salva a sessão no aparelho.
  Future<AuthSessionEntity> register({
    required String name,
    required String email,
    required String password,
  });

  /// Confere a sessão salva na API e atualiza o usuário salvo. Se a API
  /// recusar o token (401), apaga a sessão.
  Future<AuthUserEntity> fetchCurrentUser();

  /// Encerra a sessão na API (falhas ignoradas) e a apaga do aparelho.
  Future<void> logout();

  /// Exclui a conta na API (confirmada com a [password]) e, se der certo,
  /// apaga a sessão do aparelho. Falhas sobem como `AuthFailure`
  /// (`wrongPassword` para senha errada; com 401 a sessão também é apagada).
  Future<void> deleteAccount({required String password});

  /// Apaga a sessão do aparelho, sem falar com a API.
  Future<void> clearSession();
}
