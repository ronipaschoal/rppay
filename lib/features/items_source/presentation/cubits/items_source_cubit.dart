import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/items_source.dart';
import '../../domain/repositories/items_source_repository.dart';
import 'items_source_state.dart';

/// Origem dos menus e itens do drawer no build dev (selo no canto da tela).
class ItemsSourceCubit extends Cubit<ItemsSourceState> {
  final ItemsSourceRepository repository;

  late final StreamSubscription<void> _expiredSubscription;

  ItemsSourceCubit({required this.repository})
    : super(const ItemsSourceInitialState()) {
    _expiredSubscription = repository.adminSessionExpired.listen(
      (_) => _onAdminExpired(),
    );
  }

  /// Lê a origem salva no aparelho.
  Future<void> load() async {
    final source = await repository.getSource();
    final hasAdminSession = await repository.hasAdminSession();
    _emit(
      ItemsSourceLoadedState(source: source, hasAdminSession: hasAdminSession),
    );
  }

  /// Troca a origem. O rascunho sem sessão de admin válida não troca ainda:
  /// pede o login ([ItemsSourceLoadedState.loginRequired]).
  Future<void> select(ItemsSource source) async {
    final hasAdminSession = await repository.hasAdminSession();
    if (source == ItemsSource.draft && !hasAdminSession) {
      _emit(
        ItemsSourceLoadedState(
          source: state.source,
          hasAdminSession: false,
          loginRequired: true,
        ),
      );
      return;
    }
    await repository.saveSource(source);
    _emit(
      ItemsSourceLoadedState(source: source, hasAdminSession: hasAdminSession),
    );
  }

  /// O login do admin de produção deu certo: passa a mostrar o rascunho.
  Future<void> adminSignedIn() async {
    await repository.saveSource(ItemsSource.draft);
    _emit(
      const ItemsSourceLoadedState(
        source: ItemsSource.draft,
        hasAdminSession: true,
      ),
    );
  }

  /// Desistiu do login: continua na origem atual. Se ela era o rascunho (a
  /// sessão venceu), volta para dev, que não precisa de login.
  Future<void> cancelLogin() async {
    final current = state;
    if (current is! ItemsSourceLoadedState || !current.loginRequired) return;
    if (current.source == ItemsSource.draft) {
      await repository.saveSource(ItemsSource.dev);
    }
    _emit(
      ItemsSourceLoadedState(
        source: current.source == ItemsSource.draft
            ? ItemsSource.dev
            : current.source,
        hasAdminSession: current.hasAdminSession,
      ),
    );
  }

  /// Sai do admin de produção. Se o rascunho estava em uso, passa para a
  /// produção publicada (mesma API, sem precisar de login); senão mantém a
  /// origem atual.
  Future<void> logoutAdmin() async {
    await repository.logoutAdmin();
    var source = state.source;
    if (source == ItemsSource.draft) {
      source = ItemsSource.prod;
      await repository.saveSource(source);
    }
    _emit(ItemsSourceLoadedState(source: source, hasAdminSession: false));
  }

  void _onAdminExpired() {
    _emit(
      ItemsSourceLoadedState(
        source: state.source,
        hasAdminSession: false,
        loginRequired: state.source == ItemsSource.draft,
      ),
    );
  }

  void _emit(ItemsSourceState state) {
    if (!isClosed) emit(state);
  }

  @override
  Future<void> close() async {
    await _expiredSubscription.cancel();
    return super.close();
  }
}
