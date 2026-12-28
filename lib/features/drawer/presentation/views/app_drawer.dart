import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/widgets/demo_notice.dart';
import '../../domain/entities/drawer_item_entity.dart';
import '../cubits/drawer_cubit.dart';
import '../cubits/drawer_state.dart';

/// Menu lateral: cabeçalho com o usuário e os itens do [DrawerCubit] (que
/// deve estar acima na árvore). Ao tocar num item, fecha o drawer e chama
/// [onItemSelected]; quem usa o drawer executa a ação.
///
/// Depois dos itens da API vêm itens fixos do app, que não dependem do
/// admin (exigidos pelo Google Play): "Política de privacidade"
/// ([onPrivacyPolicy]) e "Excluir conta" ([onDeleteAccount]), cada um só
/// quando o callback é passado, e o aviso de app de demonstração.
class AppDrawer extends StatelessWidget {
  static const privacyPolicyLabel = 'Política de privacidade';
  static const deleteAccountLabel = 'Excluir conta';

  final String userName;
  final String accountDescription;
  final ValueChanged<DrawerItemEntity> onItemSelected;
  final VoidCallback? onPrivacyPolicy;
  final VoidCallback? onDeleteAccount;

  const AppDrawer({
    super.key,
    required this.userName,
    required this.accountDescription,
    required this.onItemSelected,
    this.onPrivacyPolicy,
    this.onDeleteAccount,
  });

  String get _initials => userName
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: BlocBuilder<DrawerCubit, DrawerState>(
        builder: (context, state) {
          return ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(),
              ...switch (state) {
                DrawerSuccessState(:final items) => [
                  for (final item in items) _buildItem(context, item),
                ],
                DrawerErrorState(:final message) => [
                  _ErrorTile(
                    message: message,
                    onRetry: () => context.read<DrawerCubit>().loadItems(),
                  ),
                ],
                _ => const [
                  Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
              },
              ..._fixedItems(context),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _fixedItems(BuildContext context) {
    void tap(VoidCallback action) {
      Navigator.pop(context);
      action();
    }

    return [
      const Divider(),
      if (onPrivacyPolicy case final action?)
        ListTile(
          leading: const Icon(
            Icons.privacy_tip_outlined,
            color: AppColors.textSecondary,
          ),
          title: const Text(privacyPolicyLabel),
          trailing: const Icon(Icons.open_in_new, size: 18),
          onTap: () => tap(action),
        ),
      if (onDeleteAccount case final action?)
        ListTile(
          leading: const Icon(Icons.delete_outline, color: AppColors.error),
          title: const Text(
            deleteAccountLabel,
            style: TextStyle(color: AppColors.error),
          ),
          onTap: () => tap(action),
        ),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: DemoNotice(),
      ),
    ];
  }

  Widget _header() {
    return UserAccountsDrawerHeader(
      decoration: const BoxDecoration(color: AppColors.primary),
      currentAccountPicture: CircleAvatar(
        backgroundColor: Colors.white,
        child: Text(
          _initials,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      ),
      accountName: Text(
        userName,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      ),
      accountEmail: Text(accountDescription),
    );
  }

  Widget _buildItem(BuildContext context, DrawerItemEntity item) {
    final color = _parseColor(item.color);
    return switch (item.kind) {
      DrawerItemKind.divider => const Divider(),
      DrawerItemKind.section => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(
          item.label ?? '',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color ?? AppColors.textSecondary,
          ),
        ),
      ),
      DrawerItemKind.item => ListTile(
        leading: Icon(
          AppIcons.of(item.icon).$1,
          color: color ?? AppColors.primary,
        ),
        title: Text(
          item.label ?? '',
          style: color == null ? null : TextStyle(color: color),
        ),
        onTap: () {
          Navigator.pop(context);
          onItemSelected(item);
        },
      ),
    };
  }

  /// `#RRGGBB` → [Color] opaca; `null` se ausente ou inválida.
  static Color? _parseColor(String? hex) {
    final value = hex == null
        ? null
        : int.tryParse(hex.substring(1), radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }
}

class _ErrorTile extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorTile({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.error_outline, color: AppColors.error),
      title: Text(message, style: const TextStyle(color: AppColors.error)),
      trailing: IconButton(
        icon: const Icon(Icons.refresh),
        tooltip: 'Tentar novamente',
        onPressed: onRetry,
      ),
    );
  }
}
