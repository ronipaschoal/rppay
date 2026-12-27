import 'package:flutter/services.dart';

/// Valores em dinheiro: sempre centavos inteiros (como a API), formatados
/// no padrão brasileiro só na hora de mostrar.
abstract final class Money {
  /// Limite por depósito e por Pix (o mesmo da API): R$ 10.000,00.
  static const maxOperationCents = 1000000;

  /// `123456` → `R$ 1.234,56` (ou `1.234,56` sem [symbol]).
  static String format(int cents, {bool symbol = true}) {
    final negative = cents < 0;
    final abs = cents.abs();
    final reais = (abs ~/ 100).toString();
    final buffer = StringBuffer();
    for (var i = 0; i < reais.length; i++) {
      if (i > 0 && (reais.length - i) % 3 == 0) buffer.write('.');
      buffer.write(reais[i]);
    }
    final value =
        '${negative ? '-' : ''}$buffer,${(abs % 100).toString().padLeft(2, '0')}';
    return symbol ? 'R\$ $value' : value;
  }

  /// Valida o valor de um depósito ou Pix com as regras da API: maior que
  /// zero, até [maxOperationCents] e, se informado, até o [availableCents].
  static String? validateOperation(int cents, {int? availableCents}) {
    if (cents <= 0) return 'Informe um valor maior que zero';
    if (cents > maxOperationCents) {
      return 'O valor máximo por operação é ${format(maxOperationCents)}';
    }
    if (availableCents != null && cents > availableCents) {
      return 'Saldo insuficiente';
    }
    return null;
  }

  /// Centavos de um texto digitado com a máscara (`1.234,56` → `123456`);
  /// só os dígitos contam. Vazio dá 0.
  static int parse(String text) {
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return digits.isEmpty ? 0 : int.parse(digits);
  }
}

/// Máscara de valor: cada dígito entra pela direita, nos centavos
/// (`1` → `0,01`, `12345` → `123,45`). O `R$` fica no prefixo do campo.
class CurrencyInputFormatter extends TextInputFormatter {
  /// Até R$ 9.999.999,99: mais que o limite, para o aviso aparecer.
  static const _maxDigits = 9;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    digits = digits.replaceFirst(RegExp(r'^0+'), '');
    if (digits.length > _maxDigits) return oldValue;
    if (digits.isEmpty) return TextEditingValue.empty;
    final text = Money.format(int.parse(digits), symbol: false);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
