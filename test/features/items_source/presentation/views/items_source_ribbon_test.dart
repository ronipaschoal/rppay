import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/app/app.dart';
import 'package:rppay/features/items_source/domain/entities/items_source.dart';
import 'package:rppay/features/items_source/domain/entities/items_source_failures.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_page/testing.dart';

import '../../../../helpers/fake_auth.dart';
import '../../../../helpers/fake_items_source.dart';

/// API falsa: a barra mostra "Dev/Prod" sem `preview` e "Rascunho `token`"
/// com ele (dev e prod têm o mesmo endereço nos testes, sem dart-define).
final _api = MockClient((request) async {
  final preview = request.url.queryParameters['preview'];
  final label = preview == null ? 'Publicado' : 'Rascunho $preview';
  final body = switch (request.url.path) {
    '/menus' => [
      {'type': 'page', 'label': label, 'icon': 'home', 'route': 'home'},
      {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
    ],
    '/drawer-items' => [
      {
        'kind': 'item',
        'label': 'Item $label',
        'icon': 'home',
        'action': 'snackbar',
        'actionValue': 'oi',
      },
    ],
    _ => null,
  };
  return body == null
      ? http.Response('', 404)
      : http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
});

Finder _banner(String message) =>
    find.byWidgetPredicate((w) => w is Banner && w.message == message);

final _ribbon = find.byKey(const Key('items-source-ribbon'));

Future<void> _wait(WidgetTester tester, {int steps = 10}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Abre o app logado e passa da Splash.
Future<void> _pumpApp(
  WidgetTester tester, {
  required bool devTools,
  FakeItemsSourceRepository? itemsSource,
}) async {
  await tester.pumpWidget(
    App(
      authRepository: FakeAuthRepository(stored: testSession()),
      devTools: devTools,
      itemsSourceRepository: itemsSource,
    ),
  );
  await tester.pump(const Duration(seconds: 2));
  await _wait(tester, steps: 20);
}

/// Toca no selo (no triângulo do canto superior direito).
Future<void> _tapRibbon(WidgetTester tester) async {
  await tester.tapAt(tester.getTopRight(_ribbon) + const Offset(-6, 6));
  await _wait(tester);
}

void main() {
  setUp(() {
    FakeWebViewPlatform.install();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('fora do build dev não há selo', (tester) async {
    await http.runWithClient(() async {
      await _pumpApp(tester, devTools: false);
      expect(find.text('Publicado'), findsOneWidget);
      expect(_ribbon, findsNothing);
      expect(find.byType(Banner), findsNothing);
    }, () => _api);
  });

  testWidgets('o App padrão dos testes (produção) não tem selo', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(
        App(authRepository: FakeAuthRepository(stored: testSession())),
      );
      await tester.pump(const Duration(seconds: 2));
      await _wait(tester, steps: 20);
      expect(_ribbon, findsNothing);
    }, () => _api);
  });

  testWidgets('no build dev o selo mostra a origem salva', (tester) async {
    await http.runWithClient(() async {
      await _pumpApp(
        tester,
        devTools: true,
        itemsSource: FakeItemsSourceRepository(source: ItemsSource.prod),
      );
      expect(_ribbon, findsOneWidget);
      expect(_banner('PROD'), findsOneWidget);
    }, () => _api);
  });

  testWidgets('trocar a origem no selo recarrega menus e drawer', (
    tester,
  ) async {
    final itemsSource = FakeItemsSourceRepository(adminSession: true);
    await http.runWithClient(() async {
      await _pumpApp(tester, devTools: true, itemsSource: itemsSource);
      expect(_banner('DEV'), findsOneWidget);
      expect(find.text('Publicado'), findsOneWidget);

      // Rascunho de produção (já há sessão de admin).
      await _tapRibbon(tester);
      expect(find.text('Origem dos menus'), findsOneWidget);
      await tester.tap(find.text('Produção (rascunho)'));
      await _wait(tester);
      expect(find.text('Origem dos menus'), findsNothing);
      expect(_banner('DRAFT'), findsOneWidget);
      expect(find.text('Rascunho preview-1'), findsOneWidget);
      expect(itemsSource.source, ItemsSource.draft);

      // O drawer também veio do rascunho.
      await tester.tap(find.text('Menu'));
      await _wait(tester);
      await tester.tap(find.text('Item Rascunho preview-1'));
      await _wait(tester);

      // Produção publicada: cache separado do de dev.
      await _tapRibbon(tester);
      await tester.tap(find.text('Produção (publicado)'));
      await _wait(tester);
      expect(_banner('PROD'), findsOneWidget);
      expect(find.text('Publicado'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('cache:prod:menus'), contains('Publicado'));
      expect(prefs.getString('cache:prod:drawer-items'), isNotNull);

      // Sair do admin de produção.
      await _tapRibbon(tester);
      await tester.tap(find.text('Sair do admin de produção'));
      await _wait(tester);
      expect(itemsSource.logoutCalls, 1);
      expect(find.text('Sair do admin de produção'), findsNothing);
      // Fora do rascunho, a origem continua a mesma.
      expect(_banner('PROD'), findsOneWidget);
      expect(itemsSource.source, ItemsSource.prod);
    }, () => _api);
  });

  testWidgets(
    'sair do admin com o rascunho em uso passa para a produção publicada',
    (tester) async {
      final itemsSource = FakeItemsSourceRepository(
        source: ItemsSource.draft,
        adminSession: true,
      );
      await http.runWithClient(() async {
        await _pumpApp(tester, devTools: true, itemsSource: itemsSource);
        expect(_banner('DRAFT'), findsOneWidget);
        expect(find.text('Rascunho preview-1'), findsOneWidget);

        await _tapRibbon(tester);
        await tester.tap(find.text('Sair do admin de produção'));
        await _wait(tester);
        expect(itemsSource.logoutCalls, 1);
        expect(itemsSource.adminSession, isFalse);
        expect(itemsSource.source, ItemsSource.prod);
        expect(_banner('PROD'), findsOneWidget);
        // Menus e drawer recarregados da produção publicada.
        expect(find.text('Publicado'), findsOneWidget);
        expect(find.text('Rascunho preview-1'), findsNothing);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('cache:prod:menus'), contains('Publicado'));
      }, () => _api);
    },
  );

  testWidgets('rascunho sem sessão pede o login e mostra os erros', (
    tester,
  ) async {
    final itemsSource = FakeItemsSourceRepository();
    await http.runWithClient(() async {
      await _pumpApp(tester, devTools: true, itemsSource: itemsSource);

      await _tapRibbon(tester);
      await tester.tap(find.text('Produção (rascunho)'));
      await _wait(tester);
      expect(find.text('Admin de produção'), findsOneWidget);
      expect(_banner('DEV'), findsOneWidget);

      // Campos vazios.
      await tester.tap(find.text('Entrar'));
      await _wait(tester);
      expect(find.text('Informe usuário e senha'), findsOneWidget);

      // Senha errada.
      await tester.enterText(
        find.byKey(const Key('admin-login-username')),
        'roni',
      );
      await tester.enterText(
        find.byKey(const Key('admin-login-password')),
        'errada',
      );
      await tester.tap(find.text('Entrar'));
      await _wait(tester);
      expect(find.text('Usuário ou senha inválidos'), findsOneWidget);

      // Muitas tentativas.
      itemsSource.loginError = const AdminLoginFailure(
        'Muitas tentativas. Tente novamente mais tarde.',
      );
      await tester.tap(find.text('Entrar'));
      await _wait(tester);
      expect(
        find.text('Muitas tentativas. Tente novamente mais tarde.'),
        findsOneWidget,
      );

      // Senha certa: fecha e mostra o rascunho.
      itemsSource.loginError = null;
      await tester.enterText(
        find.byKey(const Key('admin-login-password')),
        'senha-certa',
      );
      await tester.tap(find.text('Entrar'));
      await _wait(tester);
      expect(find.text('Admin de produção'), findsNothing);
      expect(_banner('DRAFT'), findsOneWidget);
      expect(find.text('Rascunho preview-1'), findsOneWidget);
    }, () => _api);
  });

  testWidgets('admin recusado com o rascunho em uso abre o login sozinho', (
    tester,
  ) async {
    final itemsSource = FakeItemsSourceRepository(
      source: ItemsSource.draft,
      adminSession: true,
    );
    await http.runWithClient(() async {
      await _pumpApp(tester, devTools: true, itemsSource: itemsSource);
      expect(find.text('Rascunho preview-1'), findsOneWidget);

      itemsSource.expireAdmin();
      await _wait(tester);
      expect(find.text('Admin de produção'), findsOneWidget);

      // Desistir volta para dev.
      await tester.tap(find.text('Cancelar'));
      await _wait(tester);
      await tester.tap(find.text('Dev'));
      await _wait(tester);
      expect(_banner('DEV'), findsOneWidget);
      expect(find.text('Publicado'), findsOneWidget);
    }, () => _api);
  });
}
