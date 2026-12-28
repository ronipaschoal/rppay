import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/account/domain/entities/pix_key_type.dart';

import '../../../../helpers/fake_account.dart';

void main() {
  test('fromApi lê os valores da API', () {
    expect(PixKeyType.fromApi('cpf'), PixKeyType.cpf);
    expect(PixKeyType.fromApi('random'), PixKeyType.random);
    expect(PixKeyType.fromApi('banco'), isNull);
    expect(PixKeyType.fromApi(null), isNull);
  });

  test('format deixa a chave legível', () {
    expect(PixKeyType.cpf.format('52998224725'), '529.982.247-25');
    expect(PixKeyType.cnpj.format('11222333000181'), '11.222.333/0001-81');
    expect(PixKeyType.phone.format('+5511987654321'), '+55 (11) 98765-4321');
    expect(PixKeyType.email.format('ana@example.com'), 'ana@example.com');
    // Fora do formato esperado, fica como veio.
    expect(PixKeyType.cpf.format('123'), '123');
  });

  test('a transação monta título e chave formatada', () {
    expect(testPix().title, 'Pix (simulado) enviado');
    expect(testPix().formattedPixKey, '529.982.247-25');
    expect(testPix().isIncome, isFalse);
    expect(testDeposit().title, 'Depósito');
    expect(testDeposit().formattedPixKey, isNull);
    expect(testDeposit().isIncome, isTrue);
  });
}
