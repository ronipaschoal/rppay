import 'package:equatable/equatable.dart';
import '../../domain/entities/auth_user_entity.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Ainda não se sabe se há sessão (o app acabou de abrir).
class AuthInitialState extends AuthState {
  const AuthInitialState();
}

/// Lendo a sessão salva no aparelho.
class AuthCheckingState extends AuthState {
  const AuthCheckingState();
}

/// Há uma sessão: o app pode ser usado.
class AuthAuthenticatedState extends AuthState {
  final AuthUserEntity user;

  const AuthAuthenticatedState(this.user);

  @override
  List<Object?> get props => [user];
}

/// Sem sessão: mostra o login. [message] explica por quê, quando o usuário
/// estava dentro (saiu ou a sessão expirou).
class AuthUnauthenticatedState extends AuthState {
  final String? message;

  const AuthUnauthenticatedState({this.message});

  @override
  List<Object?> get props => [message];
}
