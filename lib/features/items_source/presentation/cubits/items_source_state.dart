import 'package:equatable/equatable.dart';
import '../../domain/entities/items_source.dart';

abstract class ItemsSourceState extends Equatable {
  const ItemsSourceState();

  /// Origem em uso (o selo mostra o [ItemsSource.label]).
  ItemsSource get source => ItemsSource.dev;

  @override
  List<Object?> get props => [];
}

/// Antes de ler a escolha salva: o selo mostra DEV.
class ItemsSourceInitialState extends ItemsSourceState {
  const ItemsSourceInitialState();
}

class ItemsSourceLoadedState extends ItemsSourceState {
  @override
  final ItemsSource source;

  /// Se há sessão de admin de produção (necessária para o rascunho).
  final bool hasAdminSession;

  /// Pede o formulário de login do admin de produção: o rascunho foi
  /// escolhido sem sessão, ou a sessão venceu enquanto ele estava em uso.
  final bool loginRequired;

  const ItemsSourceLoadedState({
    required this.source,
    required this.hasAdminSession,
    this.loginRequired = false,
  });

  @override
  List<Object?> get props => [source, hasAdminSession, loginRequired];
}
