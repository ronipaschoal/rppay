import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/idempotency_key.dart';
import '../../domain/entities/account_failure.dart';
import '../../domain/repositories/account_repository.dart';
import 'deposit_state.dart';

/// Depósito feito pelo próprio usuário (por enquanto só soma ao saldo).
class DepositCubit extends Cubit<DepositState> {
  final AccountRepository repository;
  final String Function() _newKey;

  /// Chave da última tentativa que pode ter chegado à API (falha de rede ou
  /// do servidor) e o valor dela: tentar de novo o mesmo valor reaproveita a
  /// chave, e a API não deposita duas vezes.
  String? _pendingKey;
  int? _pendingAmount;

  DepositCubit({required this.repository, String Function()? newKey})
    : _newKey = newKey ?? newIdempotencyKey,
      super(const DepositInitialState());

  Future<void> deposit(int amountCents) async {
    if (state is DepositLoadingState) return;
    final key = _pendingAmount == amountCents && _pendingKey != null
        ? _pendingKey!
        : _newKey();
    _pendingKey = key;
    _pendingAmount = amountCents;
    emit(const DepositLoadingState());
    try {
      final transaction = await repository.deposit(
        amountCents: amountCents,
        idempotencyKey: key,
      );
      _pendingKey = null;
      _emit(DepositSuccessState(transaction));
    } on AccountFailure catch (e) {
      if (!_mayHaveApplied(e.type)) _pendingKey = null;
      _emit(
        DepositErrorState(
          e.message,
          sessionExpired: e.type == AccountFailureType.unauthorized,
        ),
      );
    } catch (_) {
      _emit(const DepositErrorState('Não foi possível concluir o depósito'));
    }
  }

  void _emit(DepositState state) {
    if (!isClosed) emit(state);
  }
}

/// Falhas em que a operação pode ter sido aplicada sem a resposta chegar.
bool _mayHaveApplied(AccountFailureType type) =>
    type == AccountFailureType.network || type == AccountFailureType.server;
