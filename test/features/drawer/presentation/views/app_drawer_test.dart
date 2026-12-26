import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/constants/app_colors.dart';
import 'package:rppay/features/drawer/domain/entities/drawer_item_entity.dart';
import 'package:rppay/features/drawer/domain/repositories/drawer_repository.dart';
import 'package:rppay/features/drawer/presentation/cubits/drawer_cubit.dart';
import 'package:rppay/features/drawer/presentation/views/app_drawer.dart';

class _FakeDrawerRepository implements DrawerRepository {
  _FakeDrawerRepository({this.items = const [], this.error});

  List<DrawerItemEntity> items;
  Object? error;

  /// Quando preenchido, [getItems] só responde quando ele completar.
  Completer<void>? gate;

  @override
  Future<List<DrawerItemEntity>> getItems() async {
    await gate?.future;
    if (error != null) throw error!;
    return items;
  }

  @override
  Future<List<DrawerItemEntity>?> getCachedItems() async => null;
}

const _pix = DrawerItemEntity(
  kind: DrawerItemKind.item,
  label: 'Área Pix',
  icon: 'pix',
  action: DrawerItemAction.tab,
  actionValue: 'pix',
);
const _section = DrawerItemEntity(kind: DrawerItemKind.section, label: 'Conta');
const _divider = DrawerItemEntity(kind: DrawerItemKind.divider);
const _logout = DrawerItemEntity(
  kind: DrawerItemKind.item,
  label: 'Sair da conta',
  icon: 'logout',
  color: '#D32F2F',
  action: DrawerItemAction.logout,
);

void main() {
  late List<DrawerItemEntity> selected;

  /// Monta um Scaffold com o [AppDrawer] e o abre.
  Future<void> pumpDrawer(
    WidgetTester tester,
    _FakeDrawerRepository repository,
  ) async {
    selected = [];
    final scaffoldKey = GlobalKey<ScaffoldState>();
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => DrawerCubit(repository: repository)..loadItems(),
          child: Scaffold(
            key: scaffoldKey,
            drawer: AppDrawer(
              userName: 'Maria da Silva',
              accountDescription: 'Ag: 0001 | Conta: 123456-7',
              onItemSelected: selected.add,
            ),
          ),
        ),
      ),
    );
    scaffoldKey.currentState!.openDrawer();
    await tester.pumpAndSettle();
  }

  group('AppDrawer', () {
    testWidgets('mostra o usuário no cabeçalho', (tester) async {
      await pumpDrawer(tester, _FakeDrawerRepository());

      expect(find.text('Maria da Silva'), findsOneWidget);
      expect(find.text('Ag: 0001 | Conta: 123456-7'), findsOneWidget);
      expect(find.text('MD'), findsOneWidget);
    });

    testWidgets('renderiza itens, seções e divisórias na ordem da API', (
      tester,
    ) async {
      await pumpDrawer(
        tester,
        _FakeDrawerRepository(items: [_pix, _divider, _section, _logout]),
      );

      expect(find.widgetWithText(ListTile, 'Área Pix'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Sair da conta'), findsOneWidget);
      // A seção é só um título, não um item clicável.
      expect(find.text('Conta'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Conta'), findsNothing);
      expect(find.byType(Divider), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(2));

      final pixY = tester.getTopLeft(find.text('Área Pix')).dy;
      final dividerY = tester.getTopLeft(find.byType(Divider)).dy;
      final sectionY = tester.getTopLeft(find.text('Conta')).dy;
      final logoutY = tester.getTopLeft(find.text('Sair da conta')).dy;
      expect(
        pixY < dividerY && dividerY < sectionY && sectionY < logoutY,
        true,
      );
    });

    testWidgets('aplica a cor do item ao ícone e ao texto', (tester) async {
      await pumpDrawer(tester, _FakeDrawerRepository(items: [_pix, _logout]));

      final logoutTile = find.widgetWithText(ListTile, 'Sair da conta');
      final icon = tester.widget<Icon>(
        find.descendant(of: logoutTile, matching: find.byType(Icon)),
      );
      final text = tester.widget<Text>(find.text('Sair da conta'));
      expect(icon.color, const Color(0xFFD32F2F));
      expect(text.style?.color, const Color(0xFFD32F2F));

      final pixIcon = tester.widget<Icon>(
        find.descendant(
          of: find.widgetWithText(ListTile, 'Área Pix'),
          matching: find.byType(Icon),
        ),
      );
      expect(pixIcon.color, AppColors.primary);
    });

    testWidgets('tocar num item fecha o drawer e avisa quem usa', (
      tester,
    ) async {
      await pumpDrawer(tester, _FakeDrawerRepository(items: [_pix, _logout]));

      await tester.tap(find.text('Sair da conta'));
      await tester.pumpAndSettle();

      expect(selected, [_logout]);
      expect(find.byType(AppDrawer), findsNothing);
    });

    testWidgets('mostra o carregamento enquanto a API não responde', (
      tester,
    ) async {
      final repository = _FakeDrawerRepository(items: [_pix])
        ..gate = Completer();
      selected = [];
      final scaffoldKey = GlobalKey<ScaffoldState>();
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider(
            create: (_) => DrawerCubit(repository: repository)..loadItems(),
            child: Scaffold(
              key: scaffoldKey,
              drawer: AppDrawer(
                userName: 'Maria',
                accountDescription: '',
                onItemSelected: selected.add,
              ),
            ),
          ),
        ),
      );
      scaffoldKey.currentState!.openDrawer();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      repository.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Área Pix'), findsOneWidget);
    });

    testWidgets('mostra o erro e tenta de novo', (tester) async {
      final repository = _FakeDrawerRepository(error: Exception('offline'));
      await pumpDrawer(tester, repository);

      expect(find.textContaining('Erro ao carregar o menu'), findsOneWidget);

      repository
        ..error = null
        ..items = [_pix];
      await tester.tap(find.byTooltip('Tentar novamente'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Erro ao carregar o menu'), findsNothing);
      expect(find.text('Área Pix'), findsOneWidget);
    });
  });
}
