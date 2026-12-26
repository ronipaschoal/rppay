import 'package:equatable/equatable.dart';
import '../../domain/entities/auth_user_entity.dart';

abstract class LoginState extends Equatable {
  const LoginState();

  @override
  List<Object?> get props => [];
}

class LoginInitialState extends LoginState {
  const LoginInitialState();
}

class LoginLoadingState extends LoginState {
  const LoginLoadingState();
}

class LoginSuccessState extends LoginState {
  final AuthUserEntity user;

  const LoginSuccessState(this.user);

  @override
  List<Object?> get props => [user];
}

class LoginErrorState extends LoginState {
  final String message;

  const LoginErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
