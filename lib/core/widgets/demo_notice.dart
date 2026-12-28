import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Aviso discreto de que o app é uma demonstração (exigência das lojas para
/// um app com aparência de banco que não movimenta dinheiro de verdade).
class DemoNotice extends StatelessWidget {
  static const defaultMessage =
      'App de demonstração — nenhum dinheiro real é movimentado';

  /// Usado nas telas de Pix: deixa claro que não é o Pix do Banco Central.
  static const pixMessage =
      'Pix (simulado): não tem integração com o Pix real do Banco Central '
      'e nenhum dinheiro real é movimentado.';

  final String message;

  /// Sobre o degradê azul (login e cadastro): texto branco.
  final bool onDark;

  const DemoNotice({
    super.key,
    this.message = defaultMessage,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = onDark ? Colors.white : AppColors.primaryDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: onDark
            ? Colors.white.withValues(alpha: 0.12)
            : AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12, color: color, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}
