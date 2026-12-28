import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/amount_field.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../account/domain/entities/account_transaction_entity.dart';
import '../../../account/domain/entities/pix_key_type.dart';
import '../../../account/presentation/cubits/account_cubit.dart';
import '../../../account/presentation/cubits/account_state.dart';
import '../../../account/presentation/views/receipt_view.dart';
import '../../../auth/presentation/views/widgets/auth_layout.dart';
import '../../domain/entities/pix_payment_draft_entity.dart';
import '../../domain/validators/pix_key_validator.dart';
import 'pix_confirm_view.dart';

/// Formulário do Pix: chave, valor e descrição. Continua para a
/// confirmação com a senha ([PixConfirmPage]) e, enviado o Pix, troca-se
/// pelo comprovante.
class PixTransferPage extends StatelessWidget {
  /// Saldo para avisar antes de enviar (a API confere de novo).
  final int? availableCents;

  const PixTransferPage({super.key, this.availableCents});

  /// Abre o Pix por cima da tela atual e, se ele for enviado, atualiza o
  /// saldo e o extrato do [AccountCubit] acima do [context].
  static Future<void> open(BuildContext context) async {
    final account = context.read<AccountCubit>();
    final state = account.state;
    final transaction = await Navigator.of(context)
        .push<AccountTransactionEntity>(
          MaterialPageRoute(
            builder: (_) => PixTransferPage(
              availableCents: state is AccountSuccessState
                  ? state.balanceCents
                  : null,
            ),
          ),
        );
    if (transaction != null) await account.refresh();
  }

  @override
  Widget build(BuildContext context) =>
      PixTransferView(availableCents: availableCents);
}

class PixTransferView extends StatefulWidget {
  final int? availableCents;

  const PixTransferView({super.key, this.availableCents});

  @override
  State<PixTransferView> createState() => _PixTransferViewState();
}

class _PixTransferViewState extends State<PixTransferView> {
  static const _maxDescription = 140;

  final _formKey = GlobalKey<FormState>();
  final _key = TextEditingController();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  PixKeyType _type = PixKeyType.cpf;

  @override
  void dispose() {
    _key.dispose();
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) return;
    final description = _description.text.trim().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    final draft = PixPaymentDraftEntity(
      amountCents: Money.parse(_amount.text),
      key: PixKeyValidator.normalize(_type, _key.text)!,
      keyType: _type,
      description: description.isEmpty ? null : description,
    );
    final navigator = Navigator.of(context);
    final transaction = await navigator.push<AccountTransactionEntity>(
      MaterialPageRoute(builder: (_) => PixConfirmPage(draft: draft)),
    );
    if (transaction == null || !mounted) return;
    // O comprovante toma o lugar do formulário; quem abriu o Pix recebe a
    // transação já agora e atualiza o saldo.
    await navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ReceiptPage(transaction: transaction),
      ),
      result: transaction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final available = widget.availableCents;
    return Scaffold(
      appBar: AppBar(title: const Text('Pix (simulado)')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'Para quem você quer enviar?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in PixKeyType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: _type == type,
                    onSelected: (_) => setState(() {
                      _type = type;
                      _key.clear();
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('pix-key-field'),
              controller: _key,
              keyboardType: _keyboardFor(_type),
              autocorrect: false,
              textInputAction: TextInputAction.next,
              validator: (value) => PixKeyValidator.validate(_type, value),
              decoration: authInputDecoration(
                label: 'Chave Pix (${_type.label})',
                icon: Icons.key_outlined,
              ).copyWith(hintText: _hintFor(_type)),
            ),
            const SizedBox(height: 16),
            AmountField(
              controller: _amount,
              helperText: available == null
                  ? 'Até ${Money.format(Money.maxOperationCents)} por Pix'
                  : 'Saldo disponível: ${Money.format(available)}',
              validator: (cents) =>
                  Money.validateOperation(cents, availableCents: available),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              maxLength: _maxDescription,
              textInputAction: TextInputAction.done,
              decoration: authInputDecoration(
                label: 'Descrição (opcional)',
                icon: Icons.notes_outlined,
              ),
            ),
            const SizedBox(height: 16),
            CustomButton(
              label: 'Continuar',
              icon: Icons.arrow_forward,
              onPressed: _continue,
            ),
          ],
        ),
      ),
    );
  }
}

TextInputType _keyboardFor(PixKeyType type) => switch (type) {
  PixKeyType.cpf || PixKeyType.cnpj => TextInputType.number,
  PixKeyType.email => TextInputType.emailAddress,
  PixKeyType.phone => TextInputType.phone,
  PixKeyType.random => TextInputType.text,
};

String _hintFor(PixKeyType type) => switch (type) {
  PixKeyType.cpf => '000.000.000-00',
  PixKeyType.cnpj => '00.000.000/0000-00',
  PixKeyType.email => 'nome@exemplo.com',
  PixKeyType.phone => '+55 (11) 98765-4321',
  PixKeyType.random => '123e4567-e89b-12d3-a456-426614174000',
};
