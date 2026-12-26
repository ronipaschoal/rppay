import '../../domain/entities/auth_user_entity.dart';

class AuthUserModel extends AuthUserEntity {
  const AuthUserModel({
    required super.id,
    required super.name,
    required super.email,
  });

  /// Lança [FormatException] se faltar algum campo.
  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    final (id, name, email) = (json['id'], json['name'], json['email']);
    if (id is! int || name is! String || email is! String) {
      throw const FormatException('Usuário inválido');
    }
    return AuthUserModel(id: id, name: name, email: email);
  }

  factory AuthUserModel.fromEntity(AuthUserEntity user) =>
      AuthUserModel(id: user.id, name: user.name, email: user.email);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email};
}
