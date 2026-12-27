import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/items_source.dart';
import '../cubits/items_source_cubit.dart';
import '../cubits/items_source_state.dart';

/// Chama [onChanged] quando a origem dos itens muda no selo do build dev
/// (ou o login de admin libera o rascunho), para recarregar menus e drawer.
/// Sem `ItemsSourceCubit` acima (build de produção), só devolve o [child].
class ItemsSourceListener extends StatelessWidget {
  final void Function(BuildContext context) onChanged;
  final Widget child;

  const ItemsSourceListener({
    super.key,
    required this.onChanged,
    required this.child,
  });

  static bool itemsChanged(
    ItemsSourceState previous,
    ItemsSourceState current,
  ) =>
      previous is ItemsSourceLoadedState &&
      current is ItemsSourceLoadedState &&
      (previous.source != current.source ||
          (current.source == ItemsSource.draft &&
              !previous.hasAdminSession &&
              current.hasAdminSession));

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ItemsSourceCubit?>();
    if (cubit == null) return child;
    return BlocListener<ItemsSourceCubit, ItemsSourceState>(
      bloc: cubit,
      listenWhen: itemsChanged,
      listener: (context, _) => onChanged(context),
      child: child,
    );
  }
}
