import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  final AuthRepository repository;

  LoginCubit({required this.repository}) : super(const LoginInitialState());

  Future<void> login({required String email, required String password}) async {
    if (state is LoginLoadingState) return;
    emit(const LoginLoadingState());
    try {
      final session = await repository.login(
        email: email.trim(),
        password: password,
      );
      _emit(LoginSuccessState(session.user));
    } on AuthFailure catch (e) {
      _emit(LoginErrorState(e.message));
    } catch (_) {
      _emit(const LoginErrorState('Não foi possível entrar. Tente de novo.'));
    }
  }

  void _emit(LoginState state) {
    if (!isClosed) emit(state);
  }
}
