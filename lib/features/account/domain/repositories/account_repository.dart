import '../entities/account_transaction_entity.dart';
import '../entities/pix_key_type.dart';
import '../entities/transaction_page_entity.dart';

/// Conta do usuário logado: saldo, extrato, depósito e Pix. Valores sempre
/// em centavos. Todos os métodos lançam `AccountFailure`.
abstract class AccountRepository {
  Future<int> fetchBalance();

  /// Extrato, das mais novas para as mais antigas. [before] é o
  /// `nextBefore` da página anterior; sem [limit], a API devolve 20.
  Future<TransactionPageEntity> fetchTransactions({int? limit, int? before});

  /// Deposita [amountCents] na conta (por enquanto só soma ao saldo).
  /// Repetir com a mesma [idempotencyKey] não deposita de novo.
  Future<AccountTransactionEntity> deposit({
    required int amountCents,
    required String idempotencyKey,
  });

  /// Envia um Pix (simulado: só debita da conta), confirmado com a senha.
  Future<AccountTransactionEntity> sendPix({
    required int amountCents,
    required String key,
    required PixKeyType keyType,
    String? description,
    required String password,
    required String idempotencyKey,
  });
}
