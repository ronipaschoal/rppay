import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/preview/preview_mode.dart';
import '../../domain/repositories/drawer_repository.dart';
import 'drawer_state.dart';

class DrawerCubit extends Cubit<DrawerState> {
  final DrawerRepository repository;

  DrawerCubit({required this.repository}) : super(const DrawerInitialState());

  /// Busca da API em andamento; [refresh] reaproveita em vez de repetir.
  Future<void>? _fetching;

  /// Mostra os itens salvos no aparelho (se houver) e em seguida atualiza
  /// pela API. O erro só aparece quando não há cache e a API falha.
  Future<void> loadItems() async {
    emit(const DrawerLoadingState());
    try {
      final cached = await repository.getCachedItems();
      if (cached != null && !isClosed) emit(DrawerSuccessState(cached));
    } catch (_) {
      // Sem cache utilizável: segue para a API.
    }
    await refresh();
  }

  /// Atualiza os itens pela API sem passar pelo estado de carregamento (ex.:
  /// quando o app volta para a frente da tela). Se falhar enquanto há itens
  /// na tela, mantém os itens.
  Future<void> refresh() =>
      _fetching ??= _fetch().whenComplete(() => _fetching = null);

  Future<void> _fetch() async {
    try {
      final items = await repository.getItems();
      if (!isClosed) emit(DrawerSuccessState(items));
    } catch (e) {
      if (isClosed || state is DrawerSuccessState) return;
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
