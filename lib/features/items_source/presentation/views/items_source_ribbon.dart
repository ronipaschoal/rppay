import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/items_source.dart';
import '../../domain/repositories/items_source_repository.dart';
import '../cubits/items_source_cubit.dart';
import '../cubits/items_source_state.dart';
import 'widgets/items_source_sheet.dart';

/// Selo no canto da tela (como o banner de debug do Flutter), só no build
/// dev: mostra de onde vêm os menus e os itens do drawer (DEV, PROD ou
/// DRAFT) e, ao tocar, abre a escolha da origem. Também abre sozinho o login
/// quando a sessão de admin de produção vence com o rascunho em uso.
///
/// Fica no `MaterialApp.builder`, acima do `Navigator`: abre a folha pelo
/// [navigatorKey]. Precisa de um `ItemsSourceCubit` e um
/// `ItemsSourceRepository` acima.
class ItemsSourceRibbon extends StatefulWidget {
  /// Lado (em px) do canto que recebe o toque.
  static const cornerSize = 64.0;

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const ItemsSourceRibbon({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  /// Cor do selo de cada origem (DEV laranja, como o selo do ícone dev).
  static Color colorOf(ItemsSource source) => switch (source) {
    ItemsSource.dev => const Color(0xFFEF6C00),
    ItemsSource.prod => const Color(0xFF2E7D32),
    ItemsSource.draft => const Color(0xFF6A1B9A),
  };

  @override
  State<ItemsSourceRibbon> createState() => _ItemsSourceRibbonState();
}

class _ItemsSourceRibbonState extends State<ItemsSourceRibbon> {
  bool _sheetOpen = false;

  Future<void> _openSheet() async {
    final navigatorContext = widget.navigatorKey.currentContext;
    if (_sheetOpen || navigatorContext == null) return;
    final cubit = context.read<ItemsSourceCubit>();
    final repository = context.read<ItemsSourceRepository>();
    _sheetOpen = true;
    await showModalBottomSheet<void>(
      context: navigatorContext,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => RepositoryProvider.value(
        value: repository,
        child: BlocProvider.value(
          value: cubit,
          child: const ItemsSourceSheet(),
        ),
      ),
    );
    _sheetOpen = false;
    // Fechou a folha sem entrar: desiste do login.
    await cubit.cancelLogin();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ItemsSourceCubit, ItemsSourceState>(
      listenWhen: (previous, current) =>
          current is ItemsSourceLoadedState &&
          current.loginRequired &&
          !(previous is ItemsSourceLoadedState && previous.loginRequired),
      listener: (context, state) => _openSheet(),
      builder: (context, state) => Stack(
        alignment: Alignment.topLeft,
        children: [
          widget.child,
          Positioned(
            top: 0,
            right: 0,
            width: ItemsSourceRibbon.cornerSize,
            height: ItemsSourceRibbon.cornerSize,
            // Só o triângulo do canto recebe o toque; o resto passa para o
            // app (ex.: botões do AppBar).
            child: ClipPath(
              clipper: const _CornerClipper(),
              child: GestureDetector(
                key: const Key('items-source-ribbon'),
                behavior: HitTestBehavior.opaque,
                onTap: _openSheet,
                child: Semantics(
                  button: true,
                  label: 'Origem dos menus: ${state.source.label}',
                  child: Banner(
                    message: state.source.label,
                    location: BannerLocation.topEnd,
                    color: ItemsSourceRibbon.colorOf(state.source),
                    textDirection: TextDirection.ltr,
                    layoutDirection: TextDirection.ltr,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Triângulo do canto superior direito, onde o selo é desenhado.
class _CornerClipper extends CustomClipper<Path> {
  const _CornerClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..close();

  @override
  bool shouldReclip(_CornerClipper oldClipper) => false;
}
