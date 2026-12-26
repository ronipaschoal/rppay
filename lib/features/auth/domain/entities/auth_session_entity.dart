import 'package:equatable/equatable.dart';
import 'auth_user_entity.dart';

/// Sessão aberta no login/cadastro: o token que vai no `Authorization`, até
/// quando ele vale (a API não renova: depois disso é preciso entrar de novo)
/// e o usuário dono dele.
class AuthSessionEntity extends Equatable {
  final String token;
  final DateTime expiresAt;
  final AuthUserEntity user;

  const AuthSessionEntity({
    required this.token,
    required this.expiresAt,
    required this.user,
  });

  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);

  @override
  List<Object?> get props => [token, expiresAt, user];
}
