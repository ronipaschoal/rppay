import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/auth_failure.dart';
import '../../domain/entities/auth_user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_state.dart';

/// Sessão do app inteiro: decide entre o login e a navegação principal.
class AuthCubit extends Cubit<AuthState> {
  static const sessionExpiredMessage = 'Sessão expirada. Entre novamente.';
  static const loggedOutMessage = 'Você saiu da conta';
  static const accountDeletedMessage = 'Sua conta foi excluída';

  final AuthRepository repository;

  /// Relógio usado para saber se a sessão venceu (trocado nos testes).
  final DateTime Function() _now;

  AuthCubit({required this.repository, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const AuthInitialState());

  /// Na abertura: com uma sessão salva e dentro da validade, entra direto
  /// com o usuário salvo e confere o token na API em segundo plano. Se a API
  /// recusar o token, volta ao login; se não responder (sem internet),
  /// continua dentro, como os menus salvos no aparelho.
  Future<void> checkSession() async {
    emit(const AuthCheckingState());
    final session = await repository.getStoredSession();
    if (session == null) {
      return _emit(const AuthUnauthenticatedState());
    }
    if (session.isExpiredAt(_now())) {
      await repository.clearSession();
      return _emit(
        const AuthUnauthenticatedState(message: sessionExpiredMessage),
      );
    }
    _emit(AuthAuthenticatedState(session.user));

    try {
      final user = await repository.fetchCurrentUser();
      // O usuário pode ter saído enquanto a API respondia.
      if (state is AuthAuthenticatedState) _emit(AuthAuthenticatedState(user));
    } on AuthFailure catch (e) {
      if (e.type == AuthFailureType.unauthorized &&
          state is AuthAuthenticatedState) {
        _emit(const AuthUnauthenticatedState(message: sessionExpiredMessage));
      }
    } catch (_) {
      // Outras falhas (rede, servidor): continua com o usuário salvo.
    }
  }

  /// Login ou cadastro concluído (a sessão já foi salva pelo repositório).
  void signedIn(AuthUserEntity user) => _emit(AuthAuthenticatedState(user));

  /// Uma rota da API recusou o token (401) com o usuário dentro do app:
  /// apaga a sessão e volta ao login com o aviso de sessão expirada.
  Future<void> sessionExpired() async {
    if (state is! AuthAuthenticatedState) return;
    await repository.clearSession();
    _emit(const AuthUnauthenticatedState(message: sessionExpiredMessage));
  }

  /// A conta foi excluída (o repositório já apagou a sessão): volta ao login
  /// com o aviso de conta excluída.
  void accountDeleted() =>
      _emit(const AuthUnauthenticatedState(message: accountDeletedMessage));

  /// Sai da conta. Nunca falha: sem internet a sessão só é apagada daqui.
  Future<void> logout() async {
    try {
      await repository.logout();
    } catch (_) {
      // O repositório já ignora a API; aqui é só garantia.
    }
    _emit(const AuthUnauthenticatedState(message: loggedOutMessage));
  }

  void _emit(AuthState state) {
    if (!isClosed) emit(state);
  }
}
