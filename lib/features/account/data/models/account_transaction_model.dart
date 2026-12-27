import '../../domain/entities/account_transaction_entity.dart';
import '../../domain/entities/pix_key_type.dart';

class AccountTransactionModel extends AccountTransactionEntity {
  const AccountTransactionModel({
    required super.id,
    required super.type,
    required super.amountCents,
    required super.balanceAfterCents,
    required super.createdAt,
    super.pixKey,
    super.pixKeyType,
    super.description,
  });

  /// Transação no formato da API. Lança [FormatException] se faltar algo.
  factory AccountTransactionModel.fromJson(Map<String, dynamic> json) {
    final type = switch (json['type']) {
      'deposit' => AccountTransactionType.deposit,
      'pix_out' => AccountTransactionType.pixOut,
      _ => throw const FormatException('Tipo de transação inválido'),
    };
    final id = json['id'];
    final amount = json['amountCents'];
    final balanceAfter = json['balanceAfterCents'];
    final createdAt = DateTime.tryParse(json['createdAt'] as String? ?? '');
    if (id is! int ||
        amount is! int ||
        balanceAfter is! int ||
        createdAt == null) {
      throw const FormatException('Transação inválida');
    }
    final key = json['pixKey'];
    final description = json['description'];
    return AccountTransactionModel(
      id: id,
      type: type,
      amountCents: amount,
      balanceAfterCents: balanceAfter,
      createdAt: createdAt,
      pixKey: key is String ? key : null,
      pixKeyType: PixKeyType.fromApi(json['pixKeyType']),
      description: description is String && description.isNotEmpty
          ? description
          : null,
    );
  }
}
