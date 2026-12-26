import '../../domain/entities/auth_session_entity.dart';
import 'auth_user_model.dart';

class AuthSessionModel extends AuthSessionEntity {
  const AuthSessionModel({
    required super.token,
    required super.expiresAt,
    required AuthUserModel super.user,
  });

  /// Formato da resposta de `/auth/login` e `/auth/register` (o mesmo que é
  /// salvo no aparelho). Lança [FormatException] se faltar algum campo.
  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final (token, expiresAt, user) = (
      json['token'],
      json['expiresAt'],
      json['user'],
    );
    if (token is! String ||
        token.isEmpty ||
        expiresAt is! String ||
        user is! Map<String, dynamic>) {
      throw const FormatException('Sessão inválida');
    }
    return AuthSessionModel(
      token: token,
      expiresAt: DateTime.parse(expiresAt),
      user: AuthUserModel.fromJson(user),
    );
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'user': (user as AuthUserModel).toJson(),
  };

  AuthSessionModel copyWithUser(AuthUserModel user) =>
      AuthSessionModel(token: token, expiresAt: expiresAt, user: user);
}
