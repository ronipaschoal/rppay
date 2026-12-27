import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/features/account/domain/entities/account_transaction_entity.dart';
import 'package:rppay/features/account/domain/entities/pix_key_type.dart';
import 'package:rppay/features/account/domain/entities/transaction_page_entity.dart';
import 'package:rppay/features/account/domain/repositories/account_repository.dart';

final testDate = DateTime.utc(2026, 12, 27, 15, 30);

AccountTransactionEntity testDeposit({
  int id = 1,
  int amountCents = 100000,
  int balanceAfterCents = 100000,
}) => AccountTransactionEntity(
  id: id,
  type: AccountTransactionType.deposit,
  amountCents: amountCents,
  balanceAfterCents: balanceAfterCents,
  createdAt: testDate,
);

AccountTransactionEntity testPix({
  int id = 2,
  int amountCents = 12345,
  int balanceAfterCents = 87655,
  String key = '52998224725',
  PixKeyType keyType = PixKeyType.cpf,
  String? description = 'Almoço',
}) => AccountTransactionEntity(
  id: id,
  type: AccountTransactionType.pixOut,
  amountCents: amountCents,
  balanceAfterCents: balanceAfterCents,
  pixKey: key,
  pixKeyType: keyType,
  description: description,
  createdAt: testDate,
);

/// Repositório da conta em memória para os testes dos cubits. Cada método
/// pode ser trocado por uma falha (`*Error`) ou segurado por [pending].
class FakeAccountRepository implements AccountRepository {
  int balance;
  List<TransactionPageEntity> pages;
  Object? balanceError;
  Object? transactionsError;
  Object? depositError;
  Object? pixError;
  Completer<void>? pending;

  int _nextPage = 0;
  final transactionCalls = <(int?, int?)>[];
  final depositCalls = <(int, String)>[];
  final pixCalls = <Map<String, Object?>>[];

  FakeAccountRepository({
    this.balance = 0,
    this.pages = const [TransactionPageEntity(items: [])],
  });

  @override
  Future<int> fetchBalance() async {
    await pending?.future;
    if (balanceError case final error?) throw error;
    return balance;
  }

  @override
  Future<TransactionPageEntity> fetchTransactions({
    int? limit,
    int? before,
  }) async {
    transactionCalls.add((limit, before));
    await pending?.future;
    if (transactionsError case final error?) throw error;
    // Sem before, a primeira página; com before, as seguintes, em ordem.
    if (before == null) _nextPage = 0;
    return pages[_nextPage++];
  }

  @override
  Future<AccountTransactionEntity> deposit({
    required int amountCents,
    required String idempotencyKey,
  }) async {
    depositCalls.add((amountCents, idempotencyKey));
    await pending?.future;
    if (depositError case final error?) throw error;
    balance += amountCents;
    return testDeposit(amountCents: amountCents, balanceAfterCents: balance);
  }

  @override
  Future<AccountTransactionEntity> sendPix({
    required int amountCents,
    required String key,
    required PixKeyType keyType,
    String? description,
    required String password,
    required String idempotencyKey,
  }) async {
    pixCalls.add({
      'amountCents': amountCents,
      'key': key,
      'keyType': keyType,
      'description': description,
      'password': password,
      'idempotencyKey': idempotencyKey,
    });
    await pending?.future;
    if (pixError case final error?) throw error;
    balance -= amountCents;
    return testPix(
      amountCents: amountCents,
      balanceAfterCents: balance,
      key: key,
      keyType: keyType,
      description: description,
    );
  }
}

/// A API da conta em memória (saldo, extrato, depósito e Pix), para os
/// testes de widget que usam o `AccountRepositoryImpl` de verdade. Use
/// [client] com `http.runWithClient`.
class FakeAccountApi {
  int balance;
  String password;

  /// Status para responder em todas as rotas (ex.: 401), quando definido.
  int? forceStatus;

  /// Sem internet: toda chamada falha na rede.
  bool offline = false;
  final transactions = <Map<String, Object?>>[];
  final requests = <http.Request>[];

  FakeAccountApi({this.balance = 0, this.password = 'senha-certa-1'});

  http.Response _json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  late final MockClient client = MockClient((request) async {
    if (offline) throw http.ClientException('offline');
    requests.add(request);
    if (forceStatus case final status?) {
      return _json({'error': 'Sessão expirada. Entre novamente.'}, status);
    }
    switch ((request.method, request.url.path)) {
      case ('GET', '/account'):
        return _json({'balanceCents': balance});
      case ('GET', '/account/transactions'):
        return _json({
          'items': transactions.reversed.toList(),
          'nextBefore': null,
        });
      case ('POST', '/account/deposits'):
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return _json(_add('deposit', body['amountCents'] as int, body), 201);
      case ('POST', '/pix/payments'):
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body['password'] != password) {
          return _json({
            'error': 'Senha incorreta',
            'fields': {'password': 'Senha incorreta'},
          }, 403);
        }
        final amount = body['amountCents'] as int;
        if (amount > balance) {
          return _json({'error': 'Saldo insuficiente'}, 422);
        }
        return _json(_add('pix_out', amount, body), 201);
    }
    return _json({'error': 'Rota não encontrada'}, 404);
  });

  Map<String, Object?> _add(
    String type,
    int amount,
    Map<String, dynamic> body,
  ) {
    balance += type == 'deposit' ? amount : -amount;
    final transaction = {
      'id': transactions.length + 1,
      'type': type,
      'amountCents': amount,
      'balanceAfterCents': balance,
      'pixKey': body['key'],
      'pixKeyType': body['keyType'],
      'description': body['description'],
      'createdAt': '2026-12-27T15:30:00Z',
    };
    transactions.add(transaction);
    return transaction;
  }
}
