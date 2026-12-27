import 'package:equatable/equatable.dart';

abstract class AdminLoginState extends Equatable {
  const AdminLoginState();

  @override
  List<Object?> get props => [];
}

class AdminLoginInitialState extends AdminLoginState {
  const AdminLoginInitialState();
}

class AdminLoginLoadingState extends AdminLoginState {
  const AdminLoginLoadingState();
}

class AdminLoginSuccessState extends AdminLoginState {
  const AdminLoginSuccessState();
}

class AdminLoginErrorState extends AdminLoginState {
  final String message;

  const AdminLoginErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
