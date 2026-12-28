import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import 'delete_account_state.dart';

/// Exclusão da conta (exigida pelo Google Play): confirma com a senha e
/// chama a API, que apaga a conta e todos os dados dela.
class DeleteAccountCubit extends Cubit<DeleteAccountState> {
  static const genericError =
      'Não foi possível excluir a conta. Tente de novo.';

  final AuthRepository repository;

  DeleteAccountCubit({required this.repository})
    : super(const DeleteAccountInitialState());

  Future<void> deleteAccount(String password) async {
    if (state is DeleteAccountLoadingState) return;
    emit(const DeleteAccountLoadingState());
    try {
      await repository.deleteAccount(password: password);
      _emit(const DeleteAccountSuccessState());
    } on AuthFailure catch (e) {
      _emit(
        DeleteAccountErrorState(
          // 422 só vem sem senha, que o formulário já impede.
          e.type == AuthFailureType.invalidInput
              ? (e.fields['password'] ?? e.message)
              : e.message,
          wrongPassword:
              e.type == AuthFailureType.wrongPassword ||
              e.type == AuthFailureType.invalidInput,
          sessionExpired: e.type == AuthFailureType.unauthorized,
        ),
      );
    } catch (_) {
      _emit(const DeleteAccountErrorState(genericError));
    }
  }

  /// O usuário voltou a digitar: tira o erro da tela.
  void clearError() {
    if (state is DeleteAccountErrorState) {
      _emit(const DeleteAccountInitialState());
    }
  }

  void _emit(DeleteAccountState state) {
    if (!isClosed) emit(state);
  }
}
