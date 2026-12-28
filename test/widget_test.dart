import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:rppay/app/app.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/presentation/views/login_view.dart';
import 'package:rppay/features/navigation/presentation/views/main_navigation_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_page/testing.dart';
import 'package:webview_page/webview_page.dart';

import 'helpers/fake_auth.dart';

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
      {
        'kind': 'item',
        'label': 'Sair da conta',
        'icon': 'logout',
        'action': 'logout',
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

/// Passa pela Splash (delay da SplashCubit + FadeTransition) e espera os
/// menus da API e o carregamento das abas.
Future<void> _pastSplash(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 2));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUp(() {
    FakeWebViewPlatform.install();
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('com sessão salva, o app vai da Splash à navegação principal', (
    WidgetTester tester,
  ) async {
    final repository = FakeAuthRepository(stored: testSession());
    await http.runWithClient(() async {
      await tester.pumpWidget(App(authRepository: repository));

      // Splash screen exibida imediatamente.
      expect(find.text('RPPay'), findsOneWidget);

      await _pastSplash(tester);

      // A navegação principal (bottom NavigationBar) deve estar visível.
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.text('Home'), findsOneWidget);

      // O menu webview vindo da API abre a página web.
      await tester.tap(find.text('Card'));
      await tester.pump();
      expect(find.byType(WebViewPage).hitTestable(), findsOneWidget);

      // O menu drawer abre o menu lateral com os itens da API e o usuário
      // logado no cabeçalho.
      await tester.tap(find.text('Menu'));
      await _settle(tester);
      // A da API e a que separa os itens fixos do app.
      expect(find.byType(Divider), findsNWidgets(2));
      expect(find.text('Roni Paschoal'), findsOneWidget);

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

  testWidgets('sem sessão salva, o app vai da Splash ao login', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(App(authRepository: FakeAuthRepository()));
      await _pastSplash(tester);

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(MainNavigationPage), findsNothing);
      // Nenhum aviso: o usuário não estava dentro.
      expect(find.byType(SnackBar), findsNothing);
    }, () => _api);
  });

  testWidgets('com a sessão vencida, vai ao login avisando', (tester) async {
    final repository = FakeAuthRepository(
      stored: testSession(expiresAt: DateTime.utc(2020)),
    );
    await http.runWithClient(() async {
      await tester.pumpWidget(App(authRepository: repository));
      await _pastSplash(tester);

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Sessão expirada. Entre novamente.'), findsOneWidget);
      expect(repository.stored, isNull);
    }, () => _api);
  });

  testWidgets('se a API recusar o token salvo, volta ao login avisando', (
    tester,
  ) async {
    final repository = FakeAuthRepository(stored: testSession())
      ..meError = const AuthFailure(
        AuthFailureType.unauthorized,
        'Sessão expirada. Entre novamente.',
      );
    await http.runWithClient(() async {
      await tester.pumpWidget(App(authRepository: repository));
      await _pastSplash(tester);

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Sessão expirada. Entre novamente.'), findsOneWidget);
    }, () => _api);
  });

  testWidgets('entrar pelo login abre a navegação principal', (tester) async {
    final repository = FakeAuthRepository();
    await http.runWithClient(() async {
      await tester.pumpWidget(App(authRepository: repository));
      await _pastSplash(tester);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'E-mail'),
        'roni@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha'),
        'segredo-123',
      );
      await tester.tap(find.text('Entrar').last);
      await _settle(tester);

      expect(repository.loginCalls, [('roni@example.com', 'segredo-123')]);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
    }, () => _api);
  });

  testWidgets('criar conta entra direto na navegação principal', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    await http.runWithClient(() async {
      await tester.pumpWidget(App(authRepository: repository));
      await _pastSplash(tester);

      await tester.tap(find.text('Não tem conta? Cadastre-se'));
      await _settle(tester);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nome'),
        'Roni Paschoal',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'E-mail'),
        'roni@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha'),
        'segredo-123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirmar senha'),
        'segredo-123',
      );
      await tester.tap(find.text('Criar conta').last);
      await _settle(tester);

      expect(repository.registerCalls, hasLength(1));
      // O cadastro (que estava por cima do login) foi fechado.
      expect(find.text('Criar conta'), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
    }, () => _api);
  });

  testWidgets('sair da conta volta ao login com o aviso', (tester) async {
    final repository = FakeAuthRepository(stored: testSession());
    await http.runWithClient(() async {
      await tester.pumpWidget(App(authRepository: repository));
      await _pastSplash(tester);

      await tester.tap(find.text('Menu'));
      await _settle(tester);
      await tester.tap(find.text('Sair da conta'));
      await _settle(tester);
      await tester.tap(find.text('Sair'));
      await _settle(tester);

      expect(repository.logoutCalls, 1);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Você saiu da conta'), findsOneWidget);
    }, () => _api);
  });

  testWidgets('excluir a conta pelo drawer volta ao login com o aviso', (
    tester,
  ) async {
    final repository = FakeAuthRepository(stored: testSession());
    await http.runWithClient(() async {
      await tester.pumpWidget(App(authRepository: repository));
      await _pastSplash(tester);

      await tester.tap(find.text('Menu'));
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text('Excluir conta'),
        100,
        scrollable: find
            .descendant(
              of: find.byType(Drawer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Excluir conta'));
      await _settle(tester);
      expect(find.text('Excluir sua conta do RP Pay'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'senha-do-app-1');
      await tester.ensureVisible(find.text('Excluir minha conta'));
      await tester.tap(find.text('Excluir minha conta'));
      await _settle(tester);
      await tester.tap(find.text('Excluir'));
      await _settle(tester);

      expect(repository.deleteCalls, ['senha-do-app-1']);
      expect(repository.stored, isNull);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Sua conta foi excluída'), findsOneWidget);
    }, () => _api);
  });
}
