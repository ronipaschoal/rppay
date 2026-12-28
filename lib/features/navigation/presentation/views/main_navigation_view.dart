import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_page/webview_page.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_icons.dart';
import '../../../../core/constants/legal_links.dart';
import '../../../../core/constants/web_view_constants.dart';
import '../../../../core/utils/external_link.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../account/data/repositories/account_repository_impl.dart';
import '../../../account/presentation/cubits/account_cubit.dart';
import '../../../auth/domain/entities/auth_user_entity.dart';
import '../../../auth/domain/repositories/auth_repository.dart';
import '../../../auth/presentation/cubits/auth_cubit.dart';
import '../../../auth/presentation/views/delete_account_view.dart';
import '../../../drawer/data/repositories/drawer_repository_impl.dart';
import '../../../drawer/domain/entities/drawer_item_entity.dart';
import '../../../drawer/presentation/cubits/drawer_cubit.dart';
import '../../../drawer/presentation/views/app_drawer.dart';
import '../../../drawer/presentation/views/widgets/logout_dialog.dart';
import '../../../items_source/data/repositories/items_source_drawer_repository.dart';
import '../../../items_source/data/repositories/items_source_navigation_repository.dart';
import '../../../items_source/domain/repositories/items_source_repository.dart';
import '../../../items_source/presentation/views/items_source_listener.dart';
import '../../../user/data/repositories/user_repository_impl.dart';
import '../../../user/domain/entities/user_entity.dart';
import '../../data/repositories/navigation_repository_impl.dart';
import '../../domain/entities/navigation_menu_entity.dart';
import '../cubits/navigation_cubit.dart';
import '../cubits/navigation_state.dart';
import 'navigation_registry.dart';

class MainNavigationPage extends StatelessWidget {
  /// Usuário logado (vem do `AuthCubit`, pelo `AuthGate`).
  final AuthUserEntity user;

  const MainNavigationPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    // Só no build dev há origem escolhida no selo (DEV, PROD ou DRAFT).
    final itemsSource = context.read<ItemsSourceRepository?>();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => NavigationCubit(
            repository: itemsSource == null
                ? NavigationRepositoryImpl()
                : ItemsSourceNavigationRepository(source: itemsSource),
            userRepository: UserRepositoryImpl(account: user),
            pageRoutes: navigationPages.keys.toSet(),
          )..loadMenus(),
        ),
        BlocProvider(
          // Carrega já na abertura (e não só quando o drawer abre), para que
          // os itens fiquem salvos no aparelho e o drawer abra sem internet.
          lazy: false,
          create: (context) => DrawerCubit(
            repository: itemsSource == null
                ? DrawerRepositoryImpl()
                : ItemsSourceDrawerRepository(source: itemsSource),
          )..loadItems(),
        ),
        BlocProvider(
          // Saldo e extrato: aqui (e não na Home) para a Home e a aba Pix
          // atualizarem o mesmo saldo depois de um depósito ou Pix.
          create: (context) => AccountCubit(
            repository: AccountRepositoryImpl(
              auth: context.read<AuthRepository>(),
            ),
          )..load(),
        ),
      ],
      // Trocou a origem no selo: recarrega menus e drawer na hora.
      child: ItemsSourceListener(
        onChanged: (context) {
          context.read<NavigationCubit>().loadMenus();
          context.read<DrawerCubit>().loadItems();
        },
        child: const MainNavigationView(),
      ),
    );
  }
}

class MainNavigationView extends StatefulWidget {
  const MainNavigationView({super.key});

  @override
  State<MainNavigationView> createState() => _MainNavigationViewState();
}

class _MainNavigationViewState extends State<MainNavigationView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  bool _isDrawerOpen = false;

  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Ao voltar para a frente da tela, atualiza menus e drawer em silêncio:
    // se a API falhar, continua mostrando o que já está na tela.
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        context.read<NavigationCubit>().refresh();
        context.read<DrawerCubit>().refresh();
        context.read<AccountCubit>().refresh();
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NavigationCubit, NavigationState>(
      builder: (context, state) {
        if (state is NavigationSuccessState) {
          return _buildNavigation(context, state);
        }

        if (state is NavigationErrorState) {
          return Scaffold(
            body: _ErrorMessage(
              message: state.message,
              onRetry: () => context.read<NavigationCubit>().loadMenus(),
            ),
          );
        }

        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }

  Widget _buildNavigation(BuildContext context, NavigationSuccessState state) {
    return Scaffold(
      key: _scaffoldKey,
      onDrawerChanged: (isOpen) => setState(() => _isDrawerOpen = isOpen),
      drawer: AppDrawer(
        userName: state.user.name,
        accountDescription:
            'Ag: ${state.user.agency} | Conta: ${state.user.account}',
        onItemSelected: (item) => _onDrawerItem(item, state.user),
        onPrivacyPolicy: () =>
            openExternalLink(context, LegalLinks.privacyPolicy),
        onDeleteAccount: () => DeleteAccountPage.open(context),
      ),
      body: Stack(
        children: [
          IndexedStack(
            index: state.currentIndex,
            children: [
              for (final (index, menu) in state.menus.indexed)
                _pageFor(menu, isSelected: index == state.currentIndex),
            ],
          ),
          // No web, a webview é um <iframe> que recebe os cliques mesmo com o
          // drawer desenhado por cima. Com o drawer aberto, esta camada
          // devolve os cliques ao Flutter (drawer e scrim). Fora do web, o
          // PointerInterceptor não faz nada.
          if (_isDrawerOpen)
            Positioned.fill(
              child: PointerInterceptor(child: const SizedBox.expand()),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: state.currentIndex,
        onDestinationSelected: (int index) {
          if (state.menus[index].type == NavigationMenuType.drawer) {
            _scaffoldKey.currentState?.openDrawer();
          } else {
            context.read<NavigationCubit>().changeTab(index);
          }
        },
        destinations: state.menus.map(_destinationFor).toList(),
      ),
    );
  }

  /// Executa a ação de um item do drawer (que já se fechou).
  Future<void> _onDrawerItem(DrawerItemEntity item, UserEntity user) async {
    final value = item.actionValue;
    switch (item.action) {
      case DrawerItemAction.tab when value != null:
        // Página que está na barra: só troca de aba.
        if (context.read<NavigationCubit>().selectPage(value)) return;
        // Página registrada fora da barra: abre por cima, com botão voltar
        // (o AppBar da própria página o mostra). Rotas desconhecidas são
        // ignoradas. A rota nova fica fora deste MultiBlocProvider: leva o
        // AccountCubit junto (Home e Pix usam o saldo).
        final page = navigationPages[value];
        if (page == null) return;
        final account = context.read<AccountCubit>();
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BlocProvider.value(value: account, child: page),
          ),
        );
      case DrawerItemAction.webview when value != null:
        final url = user.fillUrlPlaceholders(value);
        if (url == null) return _showMessage('Link indisponível');
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => WebViewPage(
              url: url,
              title: item.label,
              allowedHosts: WebViewConstants.allowedHosts,
              androidTextZoom: WebViewConstants.androidTextZoom,
              errorBuilder: (context, error, retry) => _ErrorMessage(
                message: 'Não foi possível carregar a página',
                onRetry: retry,
              ),
            ),
          ),
        );
      case DrawerItemAction.externalLink when value != null:
        final url = user.fillUrlPlaceholders(value);
        final uri = url == null ? null : Uri.tryParse(url);
        final opened =
            uri != null &&
            await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!opened) _showMessage('Não foi possível abrir o link');
      case DrawerItemAction.snackbar when value != null:
        _showMessage(value);
      case DrawerItemAction.logout:
        await _logout();
      default:
        break;
    }
  }

  /// Sai da conta depois de confirmado. O `AuthGate` troca esta página pelo
  /// login e mostra o aviso "Você saiu da conta".
  Future<void> _logout() async {
    if (!await showLogoutDialog(context) || !mounted) return;
    await context.read<AuthCubit>().logout();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

Widget _pageFor(NavigationMenuEntity menu, {required bool isSelected}) {
  return switch (menu) {
    NavigationMenuEntity(type: NavigationMenuType.page, :final route?) =>
      navigationPages[route] ?? const SizedBox.shrink(),
    NavigationMenuEntity(type: NavigationMenuType.webview, :final url?) =>
      WebViewPage(
        url: url,
        title: menu.label,
        allowedHosts: WebViewConstants.allowedHosts,
        androidTextZoom: WebViewConstants.androidTextZoom,
        // Abas escondidas no IndexedStack não devem capturar o botão voltar.
        handleBackNavigation: isSelected,
        errorBuilder: (context, error, retry) => _ErrorMessage(
          message: 'Não foi possível carregar a página',
          onRetry: retry,
        ),
      ),
    // O menu "drawer" apenas abre o AppDrawer, não tem página própria.
    _ => const SizedBox.shrink(),
  };
}

NavigationDestination _destinationFor(NavigationMenuEntity menu) {
  final (icon, selectedIcon) = AppIcons.of(menu.icon);
  return NavigationDestination(
    icon: Icon(icon),
    selectedIcon: Icon(selectedIcon, color: AppColors.primary),
    label: menu.label,
  );
}

class _ErrorMessage extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorMessage({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(message, style: const TextStyle(color: AppColors.error)),
            const SizedBox(height: 16),
            CustomButton(label: 'Tentar Novamente', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
