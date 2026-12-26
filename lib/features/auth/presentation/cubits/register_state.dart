import 'package:equatable/equatable.dart';
import '../../domain/entities/auth_user_entity.dart';

abstract class RegisterState extends Equatable {
  const RegisterState();

  @override
  List<Object?> get props => [];
}

class RegisterInitialState extends RegisterState {
  const RegisterInitialState();
}

class RegisterLoadingState extends RegisterState {
  const RegisterLoadingState();
}

class RegisterSuccessState extends RegisterState {
  final AuthUserEntity user;

  const RegisterSuccessState(this.user);

  @override
  List<Object?> get props => [user];
}

/// [fieldErrors] vão embaixo de cada campo (`name`, `email`, `password`);
/// [message] é o erro geral, `null` quando os erros de campo já explicam a
/// falha.
class RegisterErrorState extends RegisterState {
  final String? message;
  final Map<String, String> fieldErrors;

  const RegisterErrorState(this.message, {this.fieldErrors = const {}});

  @override
  List<Object?> get props => [message, fieldErrors];
}
