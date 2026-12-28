import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/legal_links.dart';
import '../../../../core/utils/external_link.dart';
import '../../domain/repositories/auth_repository.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/delete_account_cubit.dart';
import '../cubits/delete_account_state.dart';
import 'widgets/auth_layout.dart';

/// "Excluir conta" (aberta pelo drawer): explica o que acontece, pede a
/// senha, confirma e exclui a conta na API. Depois volta ao login.
class DeleteAccountPage extends StatelessWidget {
  const DeleteAccountPage({super.key});

  /// Abre a exclusão por cima da tela atual.
  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const DeleteAccountPage()));

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          DeleteAccountCubit(repository: context.read<AuthRepository>()),
      child: const DeleteAccountView(),
    );
  }
}

class DeleteAccountView extends StatefulWidget {
  const DeleteAccountView({super.key});

  @override
  State<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<DeleteAccountView> {
  static const consequences = [
    'Seu nome, e-mail e senha são apagados.',
    'O saldo e todo o extrato (depósitos e Pix simulados) são apagados.',
    'Você sai da conta em todos os aparelhos.',
    'Não dá para desfazer: para usar o app de novo, crie outra conta.',
  ];

  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final cubit = context.read<DeleteAccountCubit>();
    if (!await showDeleteAccountDialog(context) || !mounted) return;
    await cubit.deleteAccount(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DeleteAccountCubit, DeleteAccountState>(
      listener: (context, state) {
        // O AuthGate fecha esta tela e mostra o login com o aviso.
        if (state is DeleteAccountSuccessState) {
          context.read<AuthCubit>().accountDeleted();
        } else if (state is DeleteAccountErrorState && state.sessionExpired) {
          context.read<AuthCubit>().sessionExpired();
        }
      },
      builder: (context, state) {
        final isLoading = state is DeleteAccountLoadingState;
        final error = state is DeleteAccountErrorState ? state : null;
        return Scaffold(
          appBar: AppBar(title: const Text('Excluir conta')),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const Icon(
                  Icons.delete_forever_outlined,
                  size: 48,
                  color: AppColors.error,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Excluir sua conta do RP Pay',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                for (final text in consequences)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.remove_circle_outline,
                            size: 18,
                            color: AppColors.error,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(text)),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Como este é um app de demonstração, nenhum dinheiro real '
                  'é perdido.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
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
                      context.read<DeleteAccountCubit>().clearError();
                    }
                  },
                  onFieldSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isLoading ? null : _submit,
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Excluir minha conta'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => Navigator.of(context).maybePop(),
                  child: const Text('Cancelar'),
                ),
                const SizedBox(height: 16),
                Text.rich(
                  TextSpan(
                    text:
                        'Sem acesso ao app? Peça a exclusão pelo e-mail '
                        '${LegalLinks.contactEmail}. ',
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: InkWell(
                          onTap: () => openExternalLink(
                            context,
                            LegalLinks.deleteAccount,
                          ),
                          child: const Text(
                            'Saiba mais',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Última confirmação antes de excluir. Retorna `true` só se confirmar.
Future<bool> showDeleteAccountDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => PointerInterceptor(
      child: AlertDialog(
        title: const Text('Excluir conta definitivamente?'),
        content: const Text(
          'Sua conta, saldo e extrato serão apagados e não poderão ser '
          'recuperados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    ),
  );
  return confirmed ?? false;
}
