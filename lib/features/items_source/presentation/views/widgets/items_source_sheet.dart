import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../domain/entities/items_source.dart';
import '../../cubits/items_source_cubit.dart';
import '../../cubits/items_source_state.dart';
import 'admin_login_form.dart';

/// Escolha da origem dos menus e itens do drawer (build dev). Mostra o login
/// do admin de produção quando o rascunho o exige.
class ItemsSourceSheet extends StatelessWidget {
  const ItemsSourceSheet({super.key});

  static String titleOf(ItemsSource source) => switch (source) {
    ItemsSource.dev => 'Dev',
    ItemsSource.prod => 'Produção (publicado)',
    ItemsSource.draft => 'Produção (rascunho)',
  };

  static String _subtitleOf(ItemsSource source) => switch (source) {
    ItemsSource.dev => 'API de dev (padrão)',
    ItemsSource.prod => 'Itens publicados na API de produção',
    ItemsSource.draft => 'Rascunho da API de produção (login de admin)',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: BlocBuilder<ItemsSourceCubit, ItemsSourceState>(
          builder: (context, state) {
            final cubit = context.read<ItemsSourceCubit>();
            if (state is ItemsSourceLoadedState && state.loginRequired) {
              return AdminLoginForm(onCancel: cubit.cancelLogin);
            }
            final hasAdminSession =
                state is ItemsSourceLoadedState && state.hasAdminSession;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Origem dos menus',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Barra inferior e menu lateral. O resto do app (conta, '
                  'saldo, Pix…) continua na API de dev.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 8),
                for (final source in ItemsSource.values)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      source == state.source
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: source == state.source
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    title: Text(titleOf(source)),
                    subtitle: Text(_subtitleOf(source)),
                    onTap: () => _select(context, source),
                  ),
                if (hasAdminSession)
                  TextButton.icon(
                    onPressed: cubit.logoutAdmin,
                    icon: const Icon(Icons.logout),
                    label: const Text('Sair do admin de produção'),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _select(BuildContext context, ItemsSource source) async {
    final cubit = context.read<ItemsSourceCubit>();
    await cubit.select(source);
    final state = cubit.state;
    // Sem login pendente, a troca já valeu: fecha a folha.
    if (context.mounted &&
        state is ItemsSourceLoadedState &&
        !state.loginRequired) {
      Navigator.of(context).pop();
    }
  }
}
