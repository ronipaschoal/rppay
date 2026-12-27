import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/network/api_client.dart';
import 'package:rppay/features/account/data/repositories/account_repository_impl.dart';
import 'package:rppay/features/account/domain/entities/account_failure.dart';
import 'package:rppay/features/account/domain/entities/account_transaction_entity.dart';
import 'package:rppay/features/account/domain/entities/pix_key_type.dart';

import '../../../../helpers/fake_auth.dart';

const _tx = {
  'id': 7,
  'type': 'deposit',
  'amountCents': 5000,
  'balanceAfterCents': 5000,
  'pixKey': null,
  'pixKeyType': null,
  'description': null,
  'createdAt': '2026-12-27T15:30:00Z',
};

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Matcher _failure(AccountFailureType type, [String? message]) => throwsA(
  isA<AccountFailure>()
      .having((f) => f.type, 'type', type)
      .having((f) => f.message, 'message', message ?? anything),
);

void main() {
  late List<http.Request> requests;
  late FakeAuthRepository auth;

  AccountRepositoryImpl repository(
    Future<http.Response> Function(http.Request) handler,
  ) {
    return AccountRepositoryImpl(
      auth: auth,
      api: ApiClient(
        client: MockClient((request) {
          requests.add(request);
          return handler(request);
        }),
        baseUrl: 'https://api.test',
      ),
    );
  }

  setUp(() {
    requests = [];
    auth = FakeAuthRepository(stored: testSession());
  });

  test('fetchBalance lê o saldo com o token da sessão', () async {
    final repo = repository((_) async => _json({'balanceCents': 12345}));

    expect(await repo.fetchBalance(), 12345);
    expect(requests.single.url.toString(), 'https://api.test/account');
    expect(requests.single.headers['Authorization'], 'Bearer ${'a' * 64}');
  });

  test('fetchTransactions manda limit e before e lê a página', () async {
    final repo = repository(
      (_) async => _json({
        'items': [_tx],
        'nextBefore': 7,
      }),
    );

    final page = await repo.fetchTransactions(limit: 20, before: 30);

    expect(
      requests.single.url.toString(),
      'https://api.test/account/transactions?limit=20&before=30',
    );
    expect(page.items.single.type, AccountTransactionType.deposit);
    expect(page.nextBefore, 7);
  });

  test('deposit manda o valor e a Idempotency-Key', () async {
    final repo = repository((_) async => _json(_tx, 201));

    final tx = await repo.deposit(amountCents: 5000, idempotencyKey: 'k-1');

    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/account/deposits');
    expect(request.headers['Idempotency-Key'], 'k-1');
    expect(jsonDecode(request.body), {'amountCents': 5000});
    expect(tx.id, 7);
  });

  test('sendPix manda chave, tipo, descrição e senha', () async {
    final repo = repository(
      (_) async => _json({
        ..._tx,
        'type': 'pix_out',
        'pixKey': 'ana@example.com',
        'pixKeyType': 'email',
      }, 201),
    );

    final tx = await repo.sendPix(
      amountCents: 1500,
      key: 'ana@example.com',
      keyType: PixKeyType.email,
      description: 'Almoço',
      password: 'segredo-123',
      idempotencyKey: 'k-2',
    );

    final request = requests.single;
    expect(request.url.path, '/pix/payments');
    expect(request.headers['Idempotency-Key'], 'k-2');
    expect(jsonDecode(request.body), {
      'amountCents': 1500,
      'key': 'ana@example.com',
      'keyType': 'email',
      'description': 'Almoço',
      'password': 'segredo-123',
    });
    expect(tx.pixKeyType, PixKeyType.email);
  });

  test('sem descrição, o campo não vai', () async {
    final repo = repository(
      (_) async => _json({..._tx, 'type': 'pix_out'}, 201),
    );

    await repo.sendPix(
      amountCents: 1,
      key: '52998224725',
      keyType: PixKeyType.cpf,
      password: 'x',
      idempotencyKey: 'k',
    );

    expect(
      (jsonDecode(requests.single.body) as Map).containsKey('description'),
      isFalse,
    );
  });

  test('cada status vira o tipo de falha certo, com a mensagem da API', () {
    final cases = {
      401: AccountFailureType.unauthorized,
      403: AccountFailureType.wrongPassword,
      404: AccountFailureType.notFound,
      422: AccountFailureType.invalidInput,
      429: AccountFailureType.tooManyRequests,
      500: AccountFailureType.server,
    };
    for (final MapEntry(key: status, value: type) in cases.entries) {
      final repo = repository(
        (_) async => _json({'error': 'Erro $status'}, status),
      );
      expect(repo.fetchBalance(), _failure(type, 'Erro $status'));
    }
  });

  test('422 traz os erros por campo (ex.: Saldo insuficiente)', () async {
    final repo = repository(
      (_) async => _json({
        'error': 'Saldo insuficiente',
        'fields': {'amountCents': 'Saldo insuficiente'},
      }, 422),
    );

    try {
      await repo.deposit(amountCents: 1, idempotencyKey: 'k');
      fail('deveria lançar');
    } on AccountFailure catch (e) {
      expect(e.message, 'Saldo insuficiente');
      expect(e.fields, {'amountCents': 'Saldo insuficiente'});
    }
  });

  test('falha de rede vira network', () {
    final repo = repository((_) async => throw http.ClientException('off'));
    expect(
      repo.fetchBalance(),
      _failure(AccountFailureType.network, 'Sem conexão com o servidor'),
    );
  });

  test('resposta fora do formato vira server', () {
    final repo = repository((_) async => _json({'balanceCents': '10'}));
    expect(repo.fetchBalance(), _failure(AccountFailureType.server));
  });

  test('sem sessão salva, já é unauthorized e não chama a API', () async {
    auth.stored = null;
    final repo = repository((_) async => _json({'balanceCents': 0}));

    await expectLater(
      repo.fetchBalance(),
      _failure(AccountFailureType.unauthorized),
    );
    expect(requests, isEmpty);
  });
}
