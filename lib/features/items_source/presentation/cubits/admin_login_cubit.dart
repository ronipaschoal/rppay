import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/items_source_failures.dart';
import '../../domain/repositories/items_source_repository.dart';
import 'admin_login_state.dart';

/// Login do admin de produção, para ver o rascunho no build dev.
class AdminLoginCubit extends Cubit<AdminLoginState> {
  final ItemsSourceRepository repository;

  AdminLoginCubit({required this.repository})
    : super(const AdminLoginInitialState());

  Future<void> login({
    required String username,
    required String password,
  }) async {
    if (state is AdminLoginLoadingState) return;
    final user = username.trim();
    if (user.isEmpty || password.isEmpty) {
      emit(const AdminLoginErrorState('Informe usuário e senha'));
      return;
    }
    emit(const AdminLoginLoadingState());
    try {
      await repository.loginAdmin(username: user, password: password);
      if (!isClosed) emit(const AdminLoginSuccessState());
    } on AdminLoginFailure catch (e) {
      if (!isClosed) emit(AdminLoginErrorState(e.message));
    } catch (_) {
      if (!isClosed) {
        emit(const AdminLoginErrorState('Erro ao entrar no admin de produção'));
      }
    }
  }
}
