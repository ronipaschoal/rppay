import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/demo_notice.dart';
import '../../../account/data/repositories/account_repository_impl.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../auth/presentation/cubits/auth_cubit.dart';
import '../../../auth/presentation/views/widgets/auth_layout.dart';
import '../../domain/entities/pix_payment_draft_entity.dart';
import '../cubits/pix_payment_cubit.dart';
import '../cubits/pix_payment_state.dart';

/// Confirmação do Pix com a senha da conta. Enviado, fecha devolvendo a
/// transação para o formulário, que abre o comprovante.
class PixConfirmPage extends StatelessWidget {
  final PixPaymentDraftEntity draft;

  const PixConfirmPage({super.key, required this.draft});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => PixPaymentCubit(
        repository: AccountRepositoryImpl(auth: context.read<AuthRepository>()),
      ),
      child: PixConfirmView(draft: draft),
    );
  }
}

class PixConfirmView extends StatefulWidget {
  final PixPaymentDraftEntity draft;

  const PixConfirmView({super.key, required this.draft});

  @override
  State<PixConfirmView> createState() => _PixConfirmViewState();
}

class _PixConfirmViewState extends State<PixConfirmView> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<PixPaymentCubit>().submit(widget.draft, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return BlocConsumer<PixPaymentCubit, PixPaymentState>(
      listener: (context, state) {
        if (state is PixPaymentSuccessState) {
          Navigator.of(context).pop(state.transaction);
        } else if (state is PixPaymentErrorState && state.sessionExpired) {
          context.read<AuthCubit>().sessionExpired();
        }
      },
      builder: (context, state) {
        final isLoading = state is PixPaymentLoadingState;
        final error = state is PixPaymentErrorState ? state : null;
        return Scaffold(
          appBar: AppBar(title: const Text('Confirmar Pix (simulado)')),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Text(
                  'Você está enviando',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  Money.format(draft.amountCents),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.key_outlined),
                        title: Text(draft.keyType.format(draft.key)),
                        subtitle: Text('Chave Pix (${draft.keyType.label})'),
                      ),
                      if (draft.description case final description?)
                        ListTile(
                          leading: const Icon(Icons.notes_outlined),
                          title: Text(description),
                          subtitle: const Text('Descrição'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const DemoNotice(message: DemoNotice.pixMessage),
                const SizedBox(height: 24),
                if (error != null && !error.wrongPassword)
                  AuthErrorBanner(message: error.message),
                PasswordField(
                  controller: _password,
                  label: 'Senha da conta',
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'Informe sua senha para confirmar'
                      : null,
                  forceErrorText: error?.wrongPassword == true
                      ? error!.message
                      : null,
                  onChanged: (_) {
                    if (error != null) {
                      context.read<PixPaymentCubit>().clearError();
                    }
                  },
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                CustomButton(
                  label: 'Confirmar Pix',
                  icon: Icons.lock_outline,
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
