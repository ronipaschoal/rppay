import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/date_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/demo_notice.dart';
import '../../domain/entities/account_transaction_entity.dart';

/// Comprovante de uma transação: aberto depois de um Pix ou depósito e ao
/// tocar num item do extrato. Só mostra os dados (não fala com a API).
class ReceiptPage extends StatelessWidget {
  final AccountTransactionEntity transaction;

  const ReceiptPage({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) => ReceiptView(transaction: transaction);
}

class ReceiptView extends StatelessWidget {
  final AccountTransactionEntity transaction;

  const ReceiptView({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    final isPix = tx.type == AccountTransactionType.pixOut;
    final color = isPix ? AppColors.primary : AppColors.success;
    return Scaffold(
      appBar: AppBar(title: const Text('Comprovante')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(
              isPix ? Icons.check_circle_outline : Icons.savings_outlined,
              color: color,
              size: 40,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isPix ? 'Pix (simulado) enviado' : 'Depósito realizado',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            Money.format(tx.amountCents),
            key: const Key('receipt-amount'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 24),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  if (tx.formattedPixKey case final key?)
                    _ReceiptRow(label: 'Chave Pix', value: key),
                  if (tx.pixKeyType case final type?)
                    _ReceiptRow(label: 'Tipo de chave', value: type.label),
                  if (tx.description case final description?)
                    _ReceiptRow(label: 'Descrição', value: description),
                  _ReceiptRow(
                    label: 'Data e hora',
                    value: DateFormatBr.dateTime(tx.createdAt),
                  ),
                  _ReceiptRow(
                    label: 'Saldo após',
                    value: Money.format(tx.balanceAfterCents),
                  ),
                  _ReceiptRow(
                    label: 'ID da transação',
                    value: '${tx.id}',
                    isLast: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          DemoNotice(
            message: isPix ? DemoNotice.pixMessage : DemoNotice.defaultMessage,
          ),
          const SizedBox(height: 24),
          CustomButton(
            label: 'Concluir',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _ReceiptRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
