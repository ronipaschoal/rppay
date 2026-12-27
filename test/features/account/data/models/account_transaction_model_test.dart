import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/account/data/models/account_transaction_model.dart';
import 'package:rppay/features/account/data/models/transaction_page_model.dart';
import 'package:rppay/features/account/domain/entities/account_transaction_entity.dart';
import 'package:rppay/features/account/domain/entities/pix_key_type.dart';

const _pix = {
  'id': 42,
  'type': 'pix_out',
  'amountCents': 12345,
  'balanceAfterCents': 87655,
  'pixKey': '52998224725',
  'pixKeyType': 'cpf',
  'description': 'Almoço',
  'createdAt': '2026-12-27T15:30:00Z',
};

void main() {
  test('lê um Pix da API', () {
    final tx = AccountTransactionModel.fromJson(_pix);
    expect(tx.id, 42);
    expect(tx.type, AccountTransactionType.pixOut);
    expect(tx.amountCents, 12345);
    expect(tx.balanceAfterCents, 87655);
    expect(tx.pixKey, '52998224725');
    expect(tx.pixKeyType, PixKeyType.cpf);
    expect(tx.description, 'Almoço');
    expect(tx.createdAt, DateTime.utc(2026, 12, 27, 15, 30));
  });

  test('lê um depósito, sem chave nem descrição', () {
    final tx = AccountTransactionModel.fromJson({
      ..._pix,
      'type': 'deposit',
      'pixKey': null,
      'pixKeyType': null,
      'description': null,
    });
    expect(tx.type, AccountTransactionType.deposit);
    expect(tx.pixKey, isNull);
    expect(tx.pixKeyType, isNull);
    expect(tx.description, isNull);
  });

  test('dados que faltam ou com tipo errado dão FormatException', () {
    for (final broken in [
      {..._pix, 'type': 'pix_in'},
      {..._pix, 'amountCents': 123.45},
      {..._pix, 'createdAt': 'ontem'},
      {..._pix}..remove('id'),
    ]) {
      expect(
        () => AccountTransactionModel.fromJson(broken),
        throwsFormatException,
      );
    }
  });

  test('página do extrato com nextBefore', () {
    final page = TransactionPageModel.fromJson({
      'items': [_pix],
      'nextBefore': 42,
    });
    expect(page.items.single.id, 42);
    expect(page.nextBefore, 42);
    expect(
      TransactionPageModel.fromJson({
        'items': [],
        'nextBefore': null,
      }).nextBefore,
      isNull,
    );
    expect(() => TransactionPageModel.fromJson({}), throwsFormatException);
  });
}
