import 'package:equatable/equatable.dart';
import '../../../account/domain/entities/account_failure.dart';
import '../../../account/domain/entities/account_transaction_entity.dart';

abstract class PixPaymentState extends Equatable {
  const PixPaymentState();

  @override
  List<Object?> get props => [];
}

class PixPaymentInitialState extends PixPaymentState {
  const PixPaymentInitialState();
}

class PixPaymentLoadingState extends PixPaymentState {
  const PixPaymentLoadingState();
}

class PixPaymentSuccessState extends PixPaymentState {
  final AccountTransactionEntity transaction;

  const PixPaymentSuccessState(this.transaction);

  @override
  List<Object?> get props => [transaction];
}

class PixPaymentErrorState extends PixPaymentState {
  final String message;

  /// Tipo da falha (senha errada, sessão expirada...), quando conhecido.
  final AccountFailureType? type;

  const PixPaymentErrorState(this.message, {this.type});

  bool get wrongPassword => type == AccountFailureType.wrongPassword;
  bool get sessionExpired => type == AccountFailureType.unauthorized;

  @override
  List<Object?> get props => [message, type];
}
