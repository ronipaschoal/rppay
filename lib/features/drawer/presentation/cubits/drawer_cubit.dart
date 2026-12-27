import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/preview/preview_mode.dart';
import '../../domain/repositories/drawer_repository.dart';
import 'drawer_state.dart';

class DrawerCubit extends Cubit<DrawerState> {
  final DrawerRepository repository;

  DrawerCubit({required this.repository}) : super(const DrawerInitialState());

  /// Busca da API em andamento; [refresh] reaproveita em vez de repetir.
  Future<void>? _fetching;

  /// Sobe a cada [loadItems]: respostas de cargas anteriores (ex.: de outra
  /// origem dos itens, no build dev) são descartadas.
  int _generation = 0;

  /// Mostra os itens salvos no aparelho (se houver) e em seguida atualiza
  /// pela API. O erro só aparece quando não há cache e a API falha.
  Future<void> loadItems() async {
    final generation = ++_generation;
    _fetching = null;
    emit(const DrawerLoadingState());
    try {
      final cached = await repository.getCachedItems();
      if (cached != null && !isClosed && generation == _generation) {
        emit(DrawerSuccessState(cached));
      }
    } catch (_) {
      // Sem cache utilizável: segue para a API.
    }
    await refresh();
  }

  /// Atualiza os itens pela API sem passar pelo estado de carregamento (ex.:
  /// quando o app volta para a frente da tela). Se falhar enquanto há itens
  /// na tela, mantém os itens.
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
      final items = await repository.getItems();
      if (!isClosed && generation == _generation) {
        emit(DrawerSuccessState(items));
      }
    } catch (e) {
      if (isClosed || generation != _generation) return;
      if (state is DrawerSuccessState) return;
      emit(
        DrawerErrorState(
          e is PreviewExpiredException
              ? e.message
              : 'Erro ao carregar o menu: ${e.toString()}',
        ),
      );
    }
  }
}
