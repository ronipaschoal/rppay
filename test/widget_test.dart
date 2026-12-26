import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:rppay/app/app.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_page/testing.dart';
import 'package:webview_page/webview_page.dart';

/// Responde como a `rppay_api`.
final _api = MockClient((request) async {
  final body = switch (request.url.path) {
    '/menus' => [
      {'type': 'page', 'label': 'Home', 'icon': 'home', 'route': 'home'},
      {'type': 'page', 'label': 'Pix', 'icon': 'pix', 'route': 'pix'},
      {
        'type': 'webview',
        'label': 'Card',
        'icon': 'credit_card',
        'url': 'https://webview.ronipaschoal.com.br/rppay/card',
      },
      {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
    ],
    '/drawer-items' => [
      {
        'kind': 'item',
        'label': 'Área Pix',
        'icon': 'pix',
        'action': 'tab',
        'actionValue': 'pix',
      },
      {'kind': 'divider'},
      {
        'kind': 'item',
        'label': 'Configurações',
        'icon': 'settings',
        'action': 'snackbar',
        'actionValue': 'Configurações em breve',
      },
    ],
    _ => null,
  };
  return body == null
      ? http.Response('', 404)
      : http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
});

/// Avança animações (drawer, snackbar) sem esperar a barra de progresso da
/// webview, que anima indefinidamente e travaria o pumpAndSettle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('o app inicia na Splash e navega para a navegação principal', (
    WidgetTester tester,
  ) async {
    FakeWebViewPlatform.install();
    SharedPreferences.setMockInitialValues({});
    await http.runWithClient(() async {
      await tester.pumpWidget(const App());

      // Splash screen exibida imediatamente.
      expect(find.text('RPPay'), findsOneWidget);

      // Aguarda o delay da SplashCubit e a navegação por FadeTransition.
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      // Aguarda os menus da API e o carregamento das abas.
      await tester.pump(const Duration(milliseconds: 500));

      // A navegação principal (bottom NavigationBar) deve estar visível.
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);

      // O menu webview vindo da API abre a página web.
      await tester.tap(find.text('Card'));
      await tester.pump();
      expect(find.byType(WebViewPage).hitTestable(), findsOneWidget);

      // O menu drawer abre o menu lateral com os itens da API.
      await tester.tap(find.text('Menu'));
      await _settle(tester);
      expect(find.byType(Divider), findsOneWidget);

      // Item com ação snackbar mostra a mensagem.
      await tester.tap(find.text('Configurações'));
      await _settle(tester);
      expect(find.text('Configurações em breve'), findsOneWidget);

      // Item com ação tab troca de aba.
      await tester.tap(find.text('Menu'));
      await _settle(tester);
      await tester.tap(find.text('Área Pix'));
      await _settle(tester);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      expect(bar.selectedIndex, 1);
    }, () => _api);
  });
}
