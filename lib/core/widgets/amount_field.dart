import 'package:flutter/material.dart';
import '../utils/money.dart';

/// Campo de valor em reais com máscara (os dígitos entram pelos centavos).
/// Leia o valor com `Money.parse(controller.text)`.
class AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? helperText;
  final bool autofocus;

  /// Recebe o valor em centavos.
  final String? Function(int cents)? validator;
  final ValueChanged<int>? onChanged;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  const AmountField({
    super.key,
    required this.controller,
    this.label = 'Valor',
    this.helperText,
    this.autofocus = false,
    this.validator,
    this.onChanged,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: TextInputType.number,
      textInputAction: textInputAction,
      inputFormatters: [CurrencyInputFormatter()],
      validator: validator == null
          ? null
          : (text) => validator!(Money.parse(text ?? '')),
      onChanged: onChanged == null
          ? null
          : (text) => onChanged!(Money.parse(text)),
      onFieldSubmitted: onFieldSubmitted,
      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        labelText: label,
        hintText: '0,00',
        prefixText: 'R\$ ',
        helperText: helperText,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
