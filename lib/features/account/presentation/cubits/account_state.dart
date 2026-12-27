import 'package:equatable/equatable.dart';
import '../../domain/entities/account_transaction_entity.dart';

abstract class AccountState extends Equatable {
  const AccountState();

  @override
  List<Object?> get props => [];
}

class AccountInitialState extends AccountState {
  const AccountInitialState();
}

class AccountLoadingState extends AccountState {
  const AccountLoadingState();
}

/// Saldo e extrato carregados (as transações das mais novas para as mais
/// antigas).
class AccountSuccessState extends AccountState {
  final int balanceCents;
  final List<AccountTransactionEntity> transactions;

  /// `before` da próxima página do extrato, ou `null` se não houver mais.
  final int? nextBefore;

  /// Buscando a próxima página ("Ver mais").
  final bool isLoadingMore;

  const AccountSuccessState({
    required this.balanceCents,
    required this.transactions,
    this.nextBefore,
    this.isLoadingMore = false,
  });

  bool get hasMore => nextBefore != null;

  AccountSuccessState copyWith({
    List<AccountTransactionEntity>? transactions,
    int? Function()? nextBefore,
    bool? isLoadingMore,
  }) => AccountSuccessState(
    balanceCents: balanceCents,
    transactions: transactions ?? this.transactions,
    nextBefore: nextBefore != null ? nextBefore() : this.nextBefore,
    isLoadingMore: isLoadingMore ?? this.isLoadingMore,
  );

  @override
  List<Object?> get props => [
    balanceCents,
    transactions,
    nextBefore,
    isLoadingMore,
  ];
}

class AccountErrorState extends AccountState {
  final String message;

  /// A API recusou o token (401): a tela manda o usuário para o login.
  final bool sessionExpired;

  const AccountErrorState(this.message, {this.sessionExpired = false});

  @override
  List<Object?> get props => [message, sessionExpired];
}
