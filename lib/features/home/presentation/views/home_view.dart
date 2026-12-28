import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/demo_notice.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../account/domain/entities/account_transaction_entity.dart';
import '../../../account/presentation/cubits/account_cubit.dart';
import '../../../account/presentation/cubits/account_state.dart';
import '../../../account/presentation/views/deposit_view.dart';
import '../../../account/presentation/views/receipt_view.dart';
import '../../../auth/presentation/cubits/auth_cubit.dart';
import '../../../pix/presentation/views/pix_transfer_view.dart';
import 'widgets/balance_card.dart';
import 'widgets/credit_card_banner.dart';
import 'widgets/investment_banner.dart';
import 'widgets/quick_actions.dart';
import 'widgets/transaction_tile.dart';

/// Início: saldo e extrato reais da conta. O [AccountCubit] vem de cima
/// (criado pela `MainNavigationPage`), porque a aba Pix também o atualiza.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => const HomeView();
}

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool _showBalance = true;

  void _openReceipt(AccountTransactionEntity transaction) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReceiptPage(transaction: transaction),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: _showBalance ? 'Esconder saldo' : 'Mostrar saldo',
            icon: Icon(_showBalance ? Icons.visibility : Icons.visibility_off),
            onPressed: () {
              setState(() {
                _showBalance = !_showBalance;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Nenhuma notificação nova')),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<AccountCubit, AccountState>(
        listener: (context, state) {
          if (state is AccountErrorState && state.sessionExpired) {
            context.read<AuthCubit>().sessionExpired();
          }
        },
        builder: (context, state) {
          if (state is AccountErrorState) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    state.message,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    label: 'Tentar Novamente',
                    onPressed: () => context.read<AccountCubit>().load(),
                  ),
                ],
              ),
            );
          }

          if (state is AccountSuccessState) {
            return RefreshIndicator(
              onRefresh: () => context.read<AccountCubit>().refresh(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Card de Saldo
                  BalanceCard(
                    showBalance: _showBalance,
                    balanceCents: state.balanceCents,
                  ),
                  const SizedBox(height: 12),
                  const DemoNotice(),
                  const SizedBox(height: 20),

                  // Ações Rápidas Horizontais
                  QuickActions(
                    onPix: () => PixTransferPage.open(context),
                    onDeposit: () => DepositPage.open(context),
                  ),
                  const SizedBox(height: 24),

                  // Card de Cartão de Crédito
                  CreditCardBanner(showBalance: _showBalance),
                  const SizedBox(height: 20),

                  // Banner de Investimentos
                  const InvestmentBanner(),
                  const SizedBox(height: 24),

                  // Cabeçalho do Extrato
                  const Text(
                    'Histórico de Transações',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Extrato real, das mais novas para as mais antigas
                  if (state.transactions.isEmpty)
                    const _EmptyStatement()
                  else
                    ...state.transactions.map(
                      (item) => TransactionTile(
                        item: item,
                        onTap: () => _openReceipt(item),
                      ),
                    ),
                  if (state.hasMore)
                    Center(
                      child: state.isLoadingMore
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(),
                            )
                          : TextButton(
                              onPressed: () =>
                                  context.read<AccountCubit>().loadMore(),
                              child: const Text('Ver mais'),
                            ),
                    ),
                ],
              ),
            );
          }

          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}

class _EmptyStatement extends StatelessWidget {
  const _EmptyStatement();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(Icons.receipt_long, size: 40, color: AppColors.textSecondary),
          SizedBox(height: 8),
          Text(
            'Nenhuma transação ainda',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 4),
          Text(
            'Faça um depósito para começar.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
