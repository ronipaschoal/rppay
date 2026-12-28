import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/demo_notice.dart';
import '../../../../core/widgets/amount_field.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../auth/presentation/cubits/auth_cubit.dart';
import '../../../auth/presentation/views/widgets/auth_layout.dart';
import '../../data/repositories/account_repository_impl.dart';
import '../../domain/entities/account_transaction_entity.dart';
import '../cubits/account_cubit.dart';
import '../cubits/deposit_cubit.dart';
import '../cubits/deposit_state.dart';
import 'receipt_view.dart';

class DepositPage extends StatelessWidget {
  const DepositPage({super.key});

  /// Abre o depósito por cima da tela atual e, se ele for feito, atualiza o
  /// saldo e o extrato do [AccountCubit] acima do [context].
  static Future<void> open(BuildContext context) async {
    final account = context.read<AccountCubit>();
    final transaction = await Navigator.of(context)
        .push<AccountTransactionEntity>(
          MaterialPageRoute(builder: (_) => const DepositPage()),
        );
    if (transaction != null) await account.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => DepositCubit(
        repository: AccountRepositoryImpl(auth: context.read<AuthRepository>()),
      ),
      child: const DepositView(),
    );
  }
}

class DepositView extends StatefulWidget {
  const DepositView({super.key});

  @override
  State<DepositView> createState() => _DepositViewState();
}

class _DepositViewState extends State<DepositView> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<DepositCubit>().deposit(Money.parse(_amount.text));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DepositCubit, DepositState>(
      listener: (context, state) {
        if (state is DepositSuccessState) {
          // O comprovante toma o lugar do formulário; quem abriu o depósito
          // recebe a transação já agora e atualiza o saldo.
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => ReceiptPage(transaction: state.transaction),
            ),
            result: state.transaction,
          );
        } else if (state is DepositErrorState && state.sessionExpired) {
          context.read<AuthCubit>().sessionExpired();
        }
      },
      builder: (context, state) {
        final isLoading = state is DepositLoadingState;
        return Scaffold(
          appBar: AppBar(title: const Text('Depositar')),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'Quanto você quer depositar?',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'O valor entra na hora no seu saldo.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                const DemoNotice(),
                const SizedBox(height: 24),
                if (state is DepositErrorState)
                  AuthErrorBanner(message: state.message),
                AmountField(
                  controller: _amount,
                  autofocus: true,
                  helperText:
                      'Até ${Money.format(Money.maxOperationCents)} por depósito',
                  validator: Money.validateOperation,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                CustomButton(
                  label: 'Depositar',
                  icon: Icons.savings_outlined,
                  isLoading: isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
