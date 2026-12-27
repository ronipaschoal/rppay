import 'package:equatable/equatable.dart';
import 'account_transaction_entity.dart';

/// Uma página do extrato, das mais novas para as mais antigas.
class TransactionPageEntity extends Equatable {
  final List<AccountTransactionEntity> items;

  /// Id para pedir a próxima página (`before`), ou `null` se for a última.
  final int? nextBefore;

  const TransactionPageEntity({required this.items, this.nextBefore});

  @override
  List<Object?> get props => [items, nextBefore];
}
