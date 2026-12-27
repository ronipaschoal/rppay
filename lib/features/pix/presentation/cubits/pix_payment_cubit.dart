import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../../account/domain/entities/account_failure.dart';
import '../../../account/domain/repositories/account_repository.dart';
import '../../domain/entities/pix_payment_draft_entity.dart';
import 'pix_payment_state.dart';

/// Envio do Pix confirmado com a senha da conta.
class PixPaymentCubit extends Cubit<PixPaymentState> {
  final AccountRepository repository;
  final String Function() _newKey;

  /// Chave da última tentativa que pode ter chegado à API (falha de rede ou
  /// do servidor) e o Pix dela: repetir o mesmo Pix reaproveita a chave, e a
  /// API não debita duas vezes.
  String? _pendingKey;
  PixPaymentDraftEntity? _pendingDraft;

  PixPaymentCubit({required this.repository, String Function()? newKey})
    : _newKey = newKey ?? newIdempotencyKey,
      super(const PixPaymentInitialState());

  Future<void> submit(PixPaymentDraftEntity draft, String password) async {
    if (state is PixPaymentLoadingState) return;
    final key = _pendingDraft == draft && _pendingKey != null
        ? _pendingKey!
        : _newKey();
    _pendingKey = key;
    _pendingDraft = draft;
    emit(const PixPaymentLoadingState());
    try {
      final transaction = await repository.sendPix(
        amountCents: draft.amountCents,
        key: draft.key,
        keyType: draft.keyType,
        description: draft.description,
        password: password,
        idempotencyKey: key,
      );
      _pendingKey = null;
      _emit(PixPaymentSuccessState(transaction));
    } on AccountFailure catch (e) {
      if (e.type != AccountFailureType.network &&
          e.type != AccountFailureType.server) {
        // Recusado pela API: nada foi aplicado, a próxima tentativa é nova.
        _pendingKey = null;
      }
      _emit(PixPaymentErrorState(e.message, type: e.type));
    } catch (_) {
      _emit(const PixPaymentErrorState('Não foi possível enviar o Pix'));
    }
  }

  /// Limpa o erro (ex.: o usuário voltou a digitar a senha).
  void clearError() {
    if (state is PixPaymentErrorState) emit(const PixPaymentInitialState());
  }

  void _emit(PixPaymentState state) {
    if (!isClosed) emit(state);
  }
}
