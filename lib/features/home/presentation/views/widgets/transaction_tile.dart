import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/utils/date_format.dart';
import '../../../../../core/utils/money.dart';
import '../../../../account/domain/entities/account_transaction_entity.dart';

/// Item do extrato; o toque abre o comprovante.
class TransactionTile extends StatelessWidget {
  final AccountTransactionEntity item;
  final VoidCallback? onTap;

  /// Relógio para "Hoje"/"Ontem" (trocado nos testes).
  final DateTime? now;

  const TransactionTile({super.key, required this.item, this.onTap, this.now});

  @override
  Widget build(BuildContext context) {
    final (iconData, iconColor) = item.isIncome
        ? (Icons.arrow_downward, Colors.green)
        : (Icons.pix, AppColors.primary);
    final detail = item.isIncome
        ? 'Depósito na conta'
        : item.description ?? 'Para ${item.formattedPixKey ?? ''}';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: iconColor.withValues(alpha: 0.1),
          child: Icon(iconData, color: iconColor, size: 20),
        ),
        title: Text(
          item.title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Text(
          '$detail • ${DateFormatBr.relative(item.createdAt, now: now)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Text(
          '${item.isIncome ? '+' : '-'} ${Money.format(item.amountCents)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: item.isIncome ? Colors.green : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
