import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/preview/preview_mode.dart';
import '../../../user/domain/entities/user_entity.dart';
import '../../../user/domain/repositories/user_repository.dart';
import '../../domain/entities/navigation_menu_entity.dart';
import '../../domain/repositories/navigation_repository.dart';
import 'navigation_state.dart';

class NavigationCubit extends Cubit<NavigationState> {
  final NavigationRepository repository;
  final UserRepository userRepository;

  /// Rotas de páginas nativas que o app sabe exibir; menus `page` com outras
  /// rotas são descartados.
  final Set<String> pageRoutes;

  NavigationCubit({
    required this.repository,
    required this.userRepository,
    required this.pageRoutes,
  }) : super(const NavigationInitialState());

  /// Busca da API em andamento; [refresh] reaproveita em vez de repetir.
  Future<void>? _fetching;

  /// Sobe a cada [loadMenus]: respostas de cargas anteriores (ex.: de outra
  /// origem dos itens, no build dev) são descartadas.
  int _generation = 0;

  /// Mostra os menus salvos no aparelho (se houver) e em seguida atualiza
  /// pela API. A tela de erro só aparece quando não há cache e a API falha.
  Future<void> loadMenus() async {
    final generation = ++_generation;
    _fetching = null;
    emit(const NavigationLoadingState());
    try {
      final cached = await repository.getCachedMenus();
      if (cached != null) {
        final user = await userRepository.getUser();
        if (generation == _generation) _emitMenus(cached, user);
      }
    } catch (_) {
      // Sem cache utilizável: segue para a API.
    }
    await refresh();
  }

  /// Atualiza os menus pela API sem passar pelo estado de carregamento (ex.:
  /// quando o app volta para a frente da tela). Se falhar enquanto há menus
  /// na tela, mantém os menus.
  Future<void> refresh() {
    if (_fetching case final fetching?) return fetching;
    late final Future<void> fetching;
    fetching = _fetch().whenComplete(() {
      if (identical(_fetching, fetching)) _fetching = null;
    });
    return _fetching = fetching;
  }

  Future<void> _fetch() async {
    final generation = _generation;
    try {
      final (menus, user) = await (
        repository.getMenus(),
        userRepository.getUser(),
      ).wait;
      if (generation != _generation) return;
      if (!_emitMenus(menus, user)) {
        _emit(const NavigationErrorState('Nenhum menu disponível'));
      }
    } on ParallelWaitError catch (e) {
      if (generation != _generation) return;
      final (menusError, userError) = e.errors;
      final error = (menusError ?? userError)?.error;
      _emitError(
        error is PreviewExpiredException
            ? error.message
            : 'Erro ao carregar menus: $error',
      );
    } on PreviewExpiredException catch (e) {
      if (generation != _generation) return;
      _emitError(e.message);
    } catch (e) {
      if (generation != _generation) return;
      _emitError('Erro ao carregar menus: ${e.toString()}');
    }
  }

  /// Emite os menus que o app sabe exibir, mantendo a aba selecionada se ela
  /// continuar existindo. Retorna `false` (sem emitir) se não houver menus
  /// suficientes para a barra.
  bool _emitMenus(List<NavigationMenuEntity> menus, UserEntity user) {
    final visibleMenus = menus
        .where(
          (menu) =>
              menu.type != NavigationMenuType.page ||
              pageRoutes.contains(menu.route),
        )
        .map((menu) => _resolveUrl(menu, user))
        .nonNulls
        .toList();
    final firstPage = visibleMenus.indexWhere(
      (menu) => menu.type != NavigationMenuType.drawer,
    );
    // O NavigationBar exige ao menos 2 destinos e uma aba de conteúdo.
    if (visibleMenus.length < 2 || firstPage == -1) return false;

    final current = state;
    final previousIndex = current is NavigationSuccessState
        ? visibleMenus.indexOf(current.menus[current.currentIndex])
        : -1;
    _emit(
      NavigationSuccessState(
        menus: visibleMenus,
        user: user,
        currentIndex: previousIndex == -1 ? firstPage : previousIndex,
      ),
    );
    return true;
  }

  /// Erros só substituem a tela quando não há menus sendo exibidos.
  void _emitError(String message) {
    if (state is NavigationSuccessState) return;
    _emit(NavigationErrorState(message));
  }

  /// A busca pode terminar depois que a página (e o cubit) foi fechada.
  void _emit(NavigationState state) {
    if (!isClosed) emit(state);
  }

  /// Preenche os marcadores `{user.<campo>}` da url (ver
  /// [UserEntity.fillUrlPlaceholders]). Retorna `null` (menu descartado) se a
  /// url tiver um marcador desconhecido.
  NavigationMenuEntity? _resolveUrl(
    NavigationMenuEntity menu,
    UserEntity user,
  ) {
    final url = menu.url;
    if (url == null) return menu;
    final filled = user.fillUrlPlaceholders(url);
    if (filled == null) return null;
    if (filled == url) return menu;

    return NavigationMenuEntity(
      label: menu.label,
      icon: menu.icon,
      type: menu.type,
      route: menu.route,
      url: filled,
    );
  }

  void changeTab(int index) {
    final current = state;
    if (current is! NavigationSuccessState ||
        current.currentIndex == index ||
        index < 0 ||
        index >= current.menus.length ||
        current.menus[index].type == NavigationMenuType.drawer) {
      return;
    }
    emit(
      NavigationSuccessState(
        menus: current.menus,
        user: current.user,
        currentIndex: index,
      ),
    );
  }

  /// Seleciona a aba da página nativa [route], independente da posição
  /// definida pela API. Retorna `false` se essa página não estiver na barra.
  bool selectPage(String route) {
    final current = state;
    if (current is! NavigationSuccessState) return false;
    final index = current.menus.indexWhere(
      (menu) => menu.type == NavigationMenuType.page && menu.route == route,
    );
    if (index == -1) return false;
    changeTab(index);
    return true;
  }
}
