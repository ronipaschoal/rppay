import 'package:equatable/equatable.dart';
import 'pix_key_type.dart';

enum AccountTransactionType { deposit, pixOut }

/// Uma linha do extrato: um depósito ou um Pix enviado. Valores em centavos.
class AccountTransactionEntity extends Equatable {
  final int id;
  final AccountTransactionType type;

  /// Sempre positivo; [type] diz se entrou ou saiu.
  final int amountCents;

  /// Saldo da conta logo depois desta transação.
  final int balanceAfterCents;

  /// Só no Pix: a chave (normalizada pela API) e o tipo dela.
  final String? pixKey;
  final PixKeyType? pixKeyType;
  final String? description;
  final DateTime createdAt;

  const AccountTransactionEntity({
    required this.id,
    required this.type,
    required this.amountCents,
    required this.balanceAfterCents,
    required this.createdAt,
    this.pixKey,
    this.pixKeyType,
    this.description,
  });

  bool get isIncome => type == AccountTransactionType.deposit;

  String get title => switch (type) {
    AccountTransactionType.deposit => 'Depósito',
    AccountTransactionType.pixOut => 'Pix (simulado) enviado',
  };

  /// Chave do Pix pronta para mostrar (`null` nos depósitos).
  String? get formattedPixKey {
    final key = pixKey;
    if (key == null) return null;
    return pixKeyType?.format(key) ?? key;
  }

  @override
  List<Object?> get props => [
    id,
    type,
    amountCents,
    balanceAfterCents,
    pixKey,
    pixKeyType,
    description,
    createdAt,
  ];
}
