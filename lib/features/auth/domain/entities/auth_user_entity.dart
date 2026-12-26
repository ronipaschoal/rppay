import 'package:equatable/equatable.dart';

/// Conta do usuário final do app, como a API a devolve.
class AuthUserEntity extends Equatable {
  final int id;
  final String name;
  final String email;

  const AuthUserEntity({
    required this.id,
    required this.name,
    required this.email,
  });

  @override
  List<Object?> get props => [id, name, email];
}
