import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/widgets/custom_button.dart';
import '../../../domain/repositories/items_source_repository.dart';
import '../../cubits/admin_login_cubit.dart';
import '../../cubits/admin_login_state.dart';
import '../../cubits/items_source_cubit.dart';

/// Login do admin de produção (usuário e senha do `rppay_admin` de
/// produção), para ver o rascunho de produção no build dev. Só o token é
/// guardado; a senha some com o formulário.
class AdminLoginForm extends StatefulWidget {
  final VoidCallback onCancel;

  const AdminLoginForm({super.key, required this.onCancel});

  @override
  State<AdminLoginForm> createState() => _AdminLoginFormState();
}

class _AdminLoginFormState extends State<AdminLoginForm> {
  final _username = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          AdminLoginCubit(repository: context.read<ItemsSourceRepository>()),
      child: BlocConsumer<AdminLoginCubit, AdminLoginState>(
        listener: (context, state) async {
          if (state is! AdminLoginSuccessState) return;
          final navigator = Navigator.of(context);
          await context.read<ItemsSourceCubit>().adminSignedIn();
          navigator.pop();
        },
        builder: (context, state) {
          final loading =
              state is AdminLoginLoadingState ||
              state is AdminLoginSuccessState;
          void submit() => context.read<AdminLoginCubit>().login(
            username: _username.text,
            password: _password.text,
          );
          return AutofillGroup(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Admin de produção',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Para ver o rascunho de produção, entre com o usuário e a '
                  'senha do painel admin de produção.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('admin-login-username'),
                  controller: _username,
                  enabled: !loading,
                  autocorrect: false,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                  decoration: const InputDecoration(
                    labelText: 'Usuário',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('admin-login-password'),
                  controller: _password,
                  enabled: !loading,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => submit(),
                  decoration: const InputDecoration(
                    labelText: 'Senha',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (state is AdminLoginErrorState) ...[
                  const SizedBox(height: 12),
                  Text(
                    state.message,
                    style: const TextStyle(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: 16),
                CustomButton(
                  label: 'Entrar',
                  isLoading: loading,
                  onPressed: submit,
                ),
                TextButton(
                  onPressed: loading ? null : widget.onCancel,
                  child: const Text('Cancelar'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
