import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/utils/money.dart';

void main() {
  group('Money.format', () {
    test('formata centavos no padrão brasileiro', () {
      expect(Money.format(0), r'R$ 0,00');
      expect(Money.format(5), r'R$ 0,05');
      expect(Money.format(12345), r'R$ 123,45');
      expect(Money.format(123456), r'R$ 1.234,56');
      expect(Money.format(1000000), r'R$ 10.000,00');
      expect(Money.format(123456789012), r'R$ 1.234.567.890,12');
      expect(Money.format(-150), r'R$ -1,50');
    });

    test('sem o símbolo', () {
      expect(Money.format(123456, symbol: false), '1.234,56');
    });
  });

  test('Money.parse lê só os dígitos', () {
    expect(Money.parse('1.234,56'), 123456);
    expect(Money.parse(r'R$ 0,01'), 1);
    expect(Money.parse(''), 0);
  });

  test('Money.validateOperation segue os limites da API', () {
    expect(Money.validateOperation(0), 'Informe um valor maior que zero');
    expect(Money.validateOperation(1), isNull);
    expect(Money.validateOperation(1000000), isNull);
    expect(
      Money.validateOperation(1000001),
      r'O valor máximo por operação é R$ 10.000,00',
    );
    expect(
      Money.validateOperation(501, availableCents: 500),
      'Saldo insuficiente',
    );
    expect(Money.validateOperation(500, availableCents: 500), isNull);
  });

  group('CurrencyInputFormatter', () {
    final formatter = CurrencyInputFormatter();
    TextEditingValue type(String text, [String old = '']) =>
        formatter.formatEditUpdate(
          TextEditingValue(text: old),
          TextEditingValue(text: text),
        );

    test('os dígitos entram pelos centavos', () {
      expect(type('1').text, '0,01');
      expect(type('0,012').text, '0,12');
      expect(type('1,234').text, '12,34');
      expect(type('123456').text, '1.234,56');
    });

    test('ignora o que não é dígito e apagar tudo esvazia', () {
      expect(type('1a2b3').text, '1,23');
      expect(type('0,0').text, '');
    });

    test('o cursor vai para o fim', () {
      expect(type('123').selection, const TextSelection.collapsed(offset: 4));
    });

    test('não passa de 9 dígitos', () {
      expect(type('1234567890', '12.345.678,90').text, '12.345.678,90');
    });
  });
}
