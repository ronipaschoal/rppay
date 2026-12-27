import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/constants/web_view_constants.dart';
import 'package:rppay/features/navigation/presentation/views/main_navigation_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_page/testing.dart';
import 'package:webview_page/webview_page.dart';

import '../../../../helpers/fake_auth.dart';

const _menus = [
  {'type': 'page', 'label': 'Home', 'icon': 'home', 'route': 'home'},
  {'type': 'page', 'label': 'Pix', 'icon': 'pix', 'route': 'pix'},
  {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
];

const _drawerItems = [
  {
    'kind': 'item',
    'label': 'Área Pix',
    'icon': 'pix',
    'action': 'tab',
    'actionValue': 'pix',
  },
];

http.Response _json(Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

/// Espera os menus e os dados simulados das abas (com `Future.delayed`).
Future<void> _load(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pumpPage(WidgetTester tester, http.Client client) async {
  await http.runWithClient(() async {
    await tester.pumpWidget(withAuth(const MainNavigationPage(user: testUser)));
    await _load(tester);
  }, () => client);
}

/// Manda o app para o fundo e o traz de volta, na ordem que o sistema faz.
void _backgroundAndResume(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  setUp(FakeWebViewPlatform.install);

  testWidgets('sem internet, abre com os menus salvos no aparelho', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'cache:menus': jsonEncode(_menus),
      'cache:drawer-items': jsonEncode(_drawerItems),
    });
    final offline = MockClient((_) async => throw Exception('offline'));

    await _pumpPage(tester, offline);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
    // O único erro é o do saldo na Home (o saldo não fica salvo no aparelho).
    expect(find.textContaining('Sem conexão'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);

    // O drawer também abre com os itens salvos.
    await tester.tap(find.text('Menu'));
    await _load(tester);
    expect(find.text('Área Pix'), findsOneWidget);
  });

  testWidgets('sem internet e sem cache, mostra a tela de erro', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final offline = MockClient((_) async => throw Exception('offline'));

    await _pumpPage(tester, offline);

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.textContaining('Sem conexão com o servidor'), findsOneWidget);
    expect(find.text('Tentar Novamente'), findsOneWidget);
  });

  testWidgets('ao voltar para a frente da tela, atualiza os menus', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var menuRequests = 0;
    var drawerRequests = 0;
    final api = MockClient((request) async {
      switch (request.url.path) {
        case '/menus':
          menuRequests++;
          return _json([
            ..._menus,
            if (menuRequests > 1)
              {
                'type': 'page',
                'label': 'Extra',
                'icon': 'home',
                'route': 'home',
              },
          ]);
        case '/drawer-items':
          drawerRequests++;
          return _json(_drawerItems);
      }
      return http.Response('', 404);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(
        withAuth(const MainNavigationPage(user: testUser)),
      );
      await _load(tester);
      expect(find.text('Extra'), findsNothing);

      _backgroundAndResume(tester);
      await _load(tester);
    }, () => api);

    expect(menuRequests, 2);
    expect(drawerRequests, 2);
    expect(find.text('Extra'), findsOneWidget);
  });

  testWidgets('se a atualização falhar, continua mostrando os menus', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var online = true;
    final api = MockClient((request) async {
      if (!online) throw Exception('offline');
      return switch (request.url.path) {
        '/menus' => _json(_menus),
        '/drawer-items' => _json(_drawerItems),
        '/account' => _json({'balanceCents': 12345}),
        '/account/transactions' => _json({'items': [], 'nextBefore': null}),
        _ => http.Response('', 404),
      };
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(
        withAuth(const MainNavigationPage(user: testUser)),
      );
      await _load(tester);

      online = false;
      _backgroundAndResume(tester);
      await _load(tester);
    }, () => api);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.textContaining('Sem conexão'), findsNothing);
    // O saldo da Home também continua na tela.
    expect(find.text('R\$ 123,45'), findsOneWidget);
  });

  group('zoom de texto das webviews', () {
    const cardUrl = 'https://webview.ronipaschoal.com.br/rppay/card';
    const helpUrl = 'https://webview.ronipaschoal.com.br/rppay/help';
    final api = MockClient((request) async {
      return switch (request.url.path) {
        '/menus' => _json([
          {'type': 'page', 'label': 'Home', 'icon': 'home', 'route': 'home'},
          {
            'type': 'webview',
            'label': 'Card',
            'icon': 'credit_card',
            'url': cardUrl,
          },
          {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
        ]),
        '/drawer-items' => _json([
          {
            'kind': 'item',
            'label': 'Ajuda',
            'icon': 'help',
            'action': 'webview',
            'actionValue': helpUrl,
          },
        ]),
        _ => http.Response('', 404),
      };
    });

    WebViewPage webViewFor(WidgetTester tester, String url) => tester
        .widgetList<WebViewPage>(find.byType(WebViewPage))
        .singleWhere((page) => page.url == url);

    setUp(() => SharedPreferences.setMockInitialValues({}));

    testWidgets('a aba webview da barra usa o zoom fixo', (tester) async {
      await http.runWithClient(() async {
        await tester.pumpWidget(
          withAuth(const MainNavigationPage(user: testUser)),
        );
        await _load(tester);
        await tester.tap(find.text('Card'));
        await _load(tester);
      }, () => api);

      expect(webViewFor(tester, cardUrl).androidTextZoom, 100);
      expect(
        webViewFor(tester, cardUrl).androidTextZoom,
        WebViewConstants.androidTextZoom,
      );
    });

    testWidgets('a webview aberta pelo drawer usa o zoom fixo', (tester) async {
      await http.runWithClient(() async {
        await tester.pumpWidget(
          withAuth(const MainNavigationPage(user: testUser)),
        );
        await _load(tester);
        await tester.tap(find.text('Menu'));
        await _load(tester);
        await tester.tap(find.text('Ajuda'));
        await _load(tester);
      }, () => api);

      expect(webViewFor(tester, helpUrl).androidTextZoom, 100);
      expect(
        webViewFor(tester, helpUrl).androidTextZoom,
        WebViewConstants.androidTextZoom,
      );
    });
  });
}
