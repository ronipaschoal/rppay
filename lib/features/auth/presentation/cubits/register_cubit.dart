import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import 'register_state.dart';

class RegisterCubit extends Cubit<RegisterState> {
  final AuthRepository repository;

  RegisterCubit({required this.repository})
    : super(const RegisterInitialState());

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (state is RegisterLoadingState) return;
    emit(const RegisterLoadingState());
    try {
      final session = await repository.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
      );
      _emit(RegisterSuccessState(session.user));
    } on AuthFailure catch (e) {
      _emit(
        RegisterErrorState(
          e.fields.isEmpty ? e.message : null,
          fieldErrors: e.fields,
        ),
      );
    } catch (_) {
      _emit(
        const RegisterErrorState(
          'Não foi possível criar a conta. Tente de novo.',
        ),
      );
    }
  }

  /// O usuário editou [field]: o erro da API para ele deixa de valer.
  void clearFieldError(String field) {
    final current = state;
    if (current is! RegisterErrorState ||
        !current.fieldErrors.containsKey(field)) {
      return;
    }
    emit(
      RegisterErrorState(
        current.message,
        fieldErrors: {...current.fieldErrors}..remove(field),
      ),
    );
  }

  void _emit(RegisterState state) {
    if (!isClosed) emit(state);
  }
}
