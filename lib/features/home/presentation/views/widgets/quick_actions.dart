import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';

class QuickActions extends StatelessWidget {
  /// Abre o Pix (chave → valor → senha → comprovante).
  final VoidCallback onPix;

  /// Abre o depósito.
  final VoidCallback onDeposit;

  const QuickActions({super.key, required this.onPix, required this.onDeposit});

  @override
  Widget build(BuildContext context) {
    // Pagar, Transferir, Recarga e Cobrar ainda são simulados.
    final actions = <(IconData, String, VoidCallback?)>[
      (Icons.pix, 'Pix (simulado)', onPix),
      (Icons.savings_outlined, 'Depositar', onDeposit),
      (Icons.qr_code_scanner, 'Pagar', null),
      (Icons.swap_horiz, 'Transferir', null),
      (Icons.phone_android, 'Recarga', null),
      (Icons.receipt_long, 'Cobrar', null),
    ];
    return SizedBox(
      height: 90,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (context, index) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final (icon, label, onTap) = actions[index];
          // O toque vale no ícone e no texto.
          return InkWell(
            onTap:
                onTap ??
                () {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Ação: $label')));
                },
            borderRadius: BorderRadius.circular(12),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  child: Icon(icon, color: AppColors.primary),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
