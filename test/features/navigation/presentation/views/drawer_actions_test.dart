import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/constants/legal_links.dart';
import 'package:rppay/core/widgets/demo_notice.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_state.dart';
import 'package:rppay/features/auth/presentation/views/delete_account_view.dart';
import 'package:rppay/features/drawer/presentation/views/app_drawer.dart';
import 'package:rppay/features/navigation/presentation/views/main_navigation_view.dart';
import 'package:rppay/features/pix/presentation/views/pix_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_page/testing.dart';
import 'package:webview_page/webview_page.dart';

import '../../../../helpers/fake_auth.dart';
import '../../../../helpers/fake_url_launcher.dart';

/// Barra sem a página "pix", para testar a ação `tab` fora da barra.
const _menus = [
  {'type': 'page', 'label': 'Home', 'icon': 'home', 'route': 'home'},
  {
    'type': 'webview',
    'label': 'Card',
    'icon': 'credit_card',
    'url': 'https://webview.ronipaschoal.com.br/rppay/card',
  },
  {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
];

const _drawerItems = [
  {
    'kind': 'item',
    'label': 'Ir para Início',
    'icon': 'home',
    'action': 'tab',
    'actionValue': 'home',
  },
  {
    'kind': 'item',
    'label': 'Abrir Pix',
    'icon': 'pix',
    'action': 'tab',
    'actionValue': 'pix',
  },
  {
    'kind': 'item',
    'label': 'Cartões',
    'icon': 'credit_card',
    'action': 'tab',
    'actionValue': 'cards',
  },
  {
    'kind': 'item',
    'label': 'Ajuda',
    'icon': 'help',
    'action': 'webview',
    'actionValue': 'https://webview.ronipaschoal.com.br/rppay/help',
  },
  {
    'kind': 'item',
    'label': 'Site',
    'icon': 'web',
    'action': 'external_link',
    'actionValue': 'https://flutter.dev/?ag={user.agency}',
  },
  {
    'kind': 'item',
    'label': 'Configurações',
    'icon': 'settings',
    'action': 'snackbar',
    'actionValue': 'Configurações em breve',
  },
  {'kind': 'divider'},
  {
    'kind': 'item',
    'label': 'Sair da conta',
    'icon': 'logout',
    'action': 'logout',
  },
];

/// Avança animações sem esperar a barra de progresso da webview, que anima
/// indefinidamente e travaria o pumpAndSettle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late FakeUrlLauncher launcher;
  late int menuRequests;

  final api = MockClient((request) async {
    final body = switch (request.url.path) {
      '/menus' => _menus,
      '/drawer-items' => _drawerItems,
      _ => null,
    };
    if (request.url.path == '/menus') menuRequests++;
    return body == null
        ? http.Response('', 404)
        : http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
  });

  setUp(() {
    FakeWebViewPlatform.install();
    SharedPreferences.setMockInitialValues({});
    launcher = FakeUrlLauncher.install();
    menuRequests = 0;
  });

  /// Roda [body] com o app na navegação principal e a API falsa.
  Future<void> withApp(
    WidgetTester tester,
    Future<void> Function() body, {
    FakeAuthRepository? repository,
    AuthCubit? cubit,
  }) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(
        withAuth(
          const MainNavigationPage(user: testUser),
          repository: repository,
          cubit: cubit,
        ),
      );
      await _settle(tester);
      await body();
      await _settle(tester);
    }, () => api);
  }

  Future<void> tapDrawerItem(WidgetTester tester, String label) async {
    await tester.tap(find.text('Menu'));
    await _settle(tester);
    await tester.tap(find.text(label));
    await _settle(tester);
  }

  int selectedTab(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  group('ações do drawer', () {
    testWidgets('tab de uma página da barra troca de aba', (tester) async {
      await withApp(tester, () async {
        await tester.tap(find.text('Card'));
        await _settle(tester);
        expect(selectedTab(tester), 1);

        await tapDrawerItem(tester, 'Ir para Início');

        expect(selectedTab(tester), 0);
        expect(find.byType(BackButton), findsNothing);
      });
    });

    testWidgets('tab de uma página fora da barra abre a página por cima', (
      tester,
    ) async {
      await withApp(tester, () async {
        await tapDrawerItem(tester, 'Abrir Pix');

        expect(find.byType(PixPage), findsOneWidget);
        expect(find.byType(NavigationBar).hitTestable(), findsNothing);
        expect(find.byType(BackButton), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await _settle(tester);

        expect(find.byType(PixPage), findsNothing);
        expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
        expect(selectedTab(tester), 0);
      });
    });

    testWidgets('tab de uma rota desconhecida é ignorada', (tester) async {
      await withApp(tester, () async {
        await tapDrawerItem(tester, 'Cartões');

        expect(find.byType(BackButton), findsNothing);
        expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
        expect(selectedTab(tester), 0);
      });
    });

    testWidgets('webview abre a url numa página por cima', (tester) async {
      await withApp(tester, () async {
        await tapDrawerItem(tester, 'Ajuda');

        final pages = tester.widgetList<WebViewPage>(find.byType(WebViewPage));
        expect(
          pages.map((page) => page.url),
          contains('https://webview.ronipaschoal.com.br/rppay/help'),
        );
        expect(find.byType(BackButton), findsOneWidget);
      });
    });

    testWidgets('externalLink abre a url fora do app', (tester) async {
      await withApp(tester, () async {
        await tapDrawerItem(tester, 'Site');

        expect(launcher.launched, ['https://flutter.dev/?ag=0001']);
        expect(find.text('Não foi possível abrir o link'), findsNothing);
      });
    });

    testWidgets('externalLink avisa quando não consegue abrir', (tester) async {
      launcher.opens = false;
      await withApp(tester, () async {
        await tapDrawerItem(tester, 'Site');

        expect(find.text('Não foi possível abrir o link'), findsOneWidget);
      });
    });

    testWidgets('snackbar mostra a mensagem', (tester) async {
      await withApp(tester, () async {
        await tapDrawerItem(tester, 'Configurações');

        expect(find.text('Configurações em breve'), findsOneWidget);
      });
    });

    testWidgets('logout cancelado não muda nada', (tester) async {
      final repository = FakeAuthRepository(stored: testSession());
      final cubit = AuthCubit(repository: repository)..signedIn(testUser);
      await withApp(tester, repository: repository, cubit: cubit, () async {
        await tester.tap(find.text('Card'));
        await _settle(tester);

        await tapDrawerItem(tester, 'Sair da conta');
        expect(find.text('Sair da conta?'), findsOneWidget);

        await tester.tap(find.text('Cancelar'));
        await _settle(tester);

        expect(find.text('Sair da conta?'), findsNothing);
        expect(cubit.state, isA<AuthAuthenticatedState>());
        expect(repository.logoutCalls, 0);
        expect(selectedTab(tester), 1);
        expect(menuRequests, 1);
      });
    });

    testWidgets('logout confirmado encerra a sessão', (tester) async {
      final repository = FakeAuthRepository(stored: testSession());
      final cubit = AuthCubit(repository: repository)..signedIn(testUser);
      await withApp(tester, repository: repository, cubit: cubit, () async {
        await tapDrawerItem(tester, 'Sair da conta');
        await tester.tap(find.text('Sair'));
        await _settle(tester);

        expect(find.text('Sair da conta?'), findsNothing);
        expect(repository.logoutCalls, 1);
        expect(repository.stored, isNull);
        // Quem troca a tela pelo login é o AuthGate (ver widget_test.dart).
        expect(
          cubit.state,
          const AuthUnauthenticatedState(message: 'Você saiu da conta'),
        );
      });
    });
  });

  group('itens fixos do drawer', () {
    Future<void> tapFixedItem(WidgetTester tester, String label) async {
      await tester.tap(find.text('Menu'));
      await _settle(tester);
      await tester.scrollUntilVisible(
        find.text(label),
        100,
        scrollable: find
            .descendant(
              of: find.byType(Drawer),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      // Inteiro na tela (o scroll para assim que o item aparece).
      await tester.ensureVisible(find.text(label));
      await _settle(tester);
      await tester.tap(find.text(label));
      await _settle(tester);
    }

    testWidgets('Política de privacidade abre a página no navegador', (
      tester,
    ) async {
      await withApp(tester, () async {
        await tapFixedItem(tester, AppDrawer.privacyPolicyLabel);

        expect(launcher.launched, [LegalLinks.privacyPolicy.toString()]);
        expect(find.byType(Drawer), findsNothing);
      });
    });

    testWidgets('Excluir conta abre a tela de exclusão', (tester) async {
      await withApp(tester, () async {
        await tapFixedItem(tester, AppDrawer.deleteAccountLabel);

        expect(find.byType(DeleteAccountPage), findsOneWidget);
        expect(find.byType(BackButton), findsOneWidget);
      });
    });

    testWidgets('o drawer mostra o aviso de app de demonstração', (
      tester,
    ) async {
      await withApp(tester, () async {
        await tester.tap(find.text('Menu'));
        await _settle(tester);
        await tester.scrollUntilVisible(
          find.text(DemoNotice.defaultMessage),
          100,
          scrollable: find
              .descendant(
                of: find.byType(Drawer),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.text(DemoNotice.defaultMessage), findsOneWidget);
      });
    });
  });
}
