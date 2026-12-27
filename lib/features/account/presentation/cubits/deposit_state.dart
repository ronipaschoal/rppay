import 'package:equatable/equatable.dart';
import '../../domain/entities/account_transaction_entity.dart';

abstract class DepositState extends Equatable {
  const DepositState();

  @override
  List<Object?> get props => [];
}

class DepositInitialState extends DepositState {
  const DepositInitialState();
}

class DepositLoadingState extends DepositState {
  const DepositLoadingState();
}

class DepositSuccessState extends DepositState {
  final AccountTransactionEntity transaction;

  const DepositSuccessState(this.transaction);

  @override
  List<Object?> get props => [transaction];
}

class DepositErrorState extends DepositState {
  final String message;

  /// A API recusou o token (401): a tela manda o usuário para o login.
  final bool sessionExpired;

  const DepositErrorState(this.message, {this.sessionExpired = false});

  @override
  List<Object?> get props => [message, sessionExpired];
}
