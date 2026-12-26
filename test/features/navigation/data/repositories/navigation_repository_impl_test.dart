import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rppay/core/network/api_client.dart';
import 'package:rppay/features/navigation/data/repositories/navigation_repository_impl.dart';
import 'package:rppay/features/navigation/domain/entities/navigation_menu_entity.dart';

void main() {
  group('NavigationRepositoryImpl', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('getMenus lê GET /menus e descarta menus inválidos', () async {
      late Uri requested;
      final client = MockClient((request) async {
        requested = request.url;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {
                'type': 'page',
                'label': 'Início',
                'icon': 'home',
                'route': 'home',
              },
              {
                'type': 'webview',
                'label': 'Card',
                'icon': 'credit_card',
                'url': 'https://webview.ronipaschoal.com.br/card',
              },
              {'type': 'desconhecido', 'label': 'X', 'icon': 'x'},
              {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
            ]),
          ),
          200,
        );
      });
      final repository = NavigationRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      final menus = await repository.getMenus();

      expect(requested.toString(), 'https://api.test/menus');
      expect(menus.map((m) => m.label), ['Início', 'Card', 'Menu']);
      expect(menus.map((m) => m.type), [
        NavigationMenuType.page,
        NavigationMenuType.webview,
        NavigationMenuType.drawer,
      ]);
    });

    test('getMenus propaga o erro da API', () async {
      final client = MockClient((_) async => http.Response('', 500));
      final repository = NavigationRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      expect(repository.getMenus(), throwsA(isA<ApiException>()));
    });

    test('getCachedMenus é null antes da primeira leitura da API', () async {
      final repository = NavigationRepositoryImpl(
        api: ApiClient(
          client: MockClient((_) async => http.Response('', 500)),
          baseUrl: 'https://api.test',
        ),
      );

      expect(await repository.getCachedMenus(), isNull);
    });

    test('getMenus salva a resposta, lida depois por getCachedMenus', () async {
      var online = true;
      final client = MockClient((_) async {
        if (!online) return http.Response('', 500);
        return http.Response(
          jsonEncode([
            {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
          ]),
          200,
        );
      });
      final repository = NavigationRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      final fromApi = await repository.getMenus();
      online = false;
      final cached = await NavigationRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      ).getCachedMenus();

      expect(cached, fromApi);
      expect(cached, hasLength(1));
    });

    test('getMenus com erro não apaga o cache', () async {
      var online = true;
      final client = MockClient((_) async {
        if (!online) return http.Response('', 500);
        return http.Response(
          jsonEncode([
            {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
          ]),
          200,
        );
      });
      final repository = NavigationRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      await repository.getMenus();
      online = false;
      await expectLater(repository.getMenus(), throwsA(isA<ApiException>()));

      expect(await repository.getCachedMenus(), hasLength(1));
    });
  });
}
