import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rppay/core/network/api_client.dart';
import 'package:rppay/core/preview/preview_mode.dart';
import 'package:rppay/features/drawer/data/repositories/drawer_repository_impl.dart';
import 'package:rppay/features/drawer/domain/entities/drawer_item_entity.dart';

void main() {
  group('DrawerRepositoryImpl', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('getItems lê GET /drawer-items e descarta itens inválidos', () async {
      late Uri requested;
      final client = MockClient((request) async {
        requested = request.url;
        return http.Response(
          jsonEncode([
            {
              'kind': 'item',
              'label': 'Inicio',
              'icon': 'home',
              'action': 'tab',
              'actionValue': 'home',
            },
            {'kind': 'divider'},
            {'kind': 'desconhecido'},
          ]),
          200,
        );
      });
      final repository = DrawerRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      final items = await repository.getItems();

      expect(requested.toString(), 'https://api.test/drawer-items');
      expect(items.map((i) => i.kind), [
        DrawerItemKind.item,
        DrawerItemKind.divider,
      ]);
    });

    test('getCachedItems é null antes da primeira leitura da API', () async {
      final repository = DrawerRepositoryImpl(
        api: ApiClient(
          client: MockClient((_) async => http.Response('', 500)),
          baseUrl: 'https://api.test',
        ),
      );

      expect(await repository.getCachedItems(), isNull);
    });

    test('getItems salva a resposta, lida depois por getCachedItems', () async {
      var online = true;
      final client = MockClient((_) async {
        if (!online) return http.Response('', 500);
        return http.Response(
          jsonEncode([
            {'kind': 'divider'},
          ]),
          200,
        );
      });
      final repository = DrawerRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      final fromApi = await repository.getItems();
      online = false;
      final cached = await DrawerRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      ).getCachedItems();

      expect(cached, fromApi);
      expect(cached, hasLength(1));
    });

    test('getItems com erro não apaga o cache', () async {
      var online = true;
      final client = MockClient((_) async {
        if (!online) return http.Response('', 500);
        return http.Response(
          jsonEncode([
            {'kind': 'divider'},
          ]),
          200,
        );
      });
      final repository = DrawerRepositoryImpl(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      );

      await repository.getItems();
      online = false;
      await expectLater(repository.getItems(), throwsA(isA<ApiException>()));

      expect(await repository.getCachedItems(), hasLength(1));
    });

    group('na pré-visualização', () {
      test('getItems pede o rascunho e não grava no cache', () async {
        late Uri requested;
        final client = MockClient((request) async {
          requested = request.url;
          return http.Response(
            jsonEncode([
              {'kind': 'divider'},
            ]),
            200,
          );
        });
        final preview = DrawerRepositoryImpl(
          api: ApiClient(client: client, baseUrl: 'https://api.test'),
          previewToken: 'tok',
        );

        expect(await preview.getItems(), hasLength(1));
        expect(
          requested.toString(),
          'https://api.test/drawer-items?preview=tok',
        );
        // O cache normal continua vazio, e a pré-visualização não o lê.
        final normal = DrawerRepositoryImpl(
          api: ApiClient(client: client, baseUrl: 'https://api.test'),
        );
        expect(await normal.getCachedItems(), isNull);
      });

      test('getCachedItems é sempre null, mesmo com cache salvo', () async {
        final client = MockClient(
          (_) async => http.Response(
            jsonEncode([
              {'kind': 'divider'},
            ]),
            200,
          ),
        );
        await DrawerRepositoryImpl(
          api: ApiClient(client: client, baseUrl: 'https://api.test'),
        ).getItems();

        final preview = DrawerRepositoryImpl(
          api: ApiClient(client: client, baseUrl: 'https://api.test'),
          previewToken: 'tok',
        );
        expect(await preview.getCachedItems(), isNull);
      });

      test('401 vira PreviewExpiredException', () async {
        final client = MockClient((_) async => http.Response('{}', 401));
        final preview = DrawerRepositoryImpl(
          api: ApiClient(client: client, baseUrl: 'https://api.test'),
          previewToken: 'vencido',
        );
        await expectLater(
          preview.getItems(),
          throwsA(
            isA<PreviewExpiredException>().having(
              (e) => e.message,
              'message',
              'Pré-visualização expirada — recarregue o simulador',
            ),
          ),
        );
      });

      test('fora da pré-visualização, 401 é um erro comum', () async {
        final client = MockClient((_) async => http.Response('{}', 401));
        final repository = DrawerRepositoryImpl(
          api: ApiClient(client: client, baseUrl: 'https://api.test'),
        );
        await expectLater(
          repository.getItems(),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 401)
                .having((e) => e is PreviewExpiredException, 'preview', false),
          ),
        );
      });
    });
  });
}
