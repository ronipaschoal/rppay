import '../../domain/entities/transaction_page_entity.dart';
import 'account_transaction_model.dart';

class TransactionPageModel extends TransactionPageEntity {
  const TransactionPageModel({required super.items, super.nextBefore});

  /// `{items: [...], nextBefore}` de `GET /account/transactions`.
  factory TransactionPageModel.fromJson(Map<String, dynamic> json) {
    final items = json['items'];
    if (items is! List) throw const FormatException('Extrato inválido');
    final next = json['nextBefore'];
    return TransactionPageModel(
      items: [
        for (final item in items.whereType<Map<String, dynamic>>())
          AccountTransactionModel.fromJson(item),
      ],
      nextBefore: next is int ? next : null,
    );
  }
}
