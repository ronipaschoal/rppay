import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/network/api_client.dart';
import 'package:rppay/features/drawer/data/repositories/drawer_repository_impl.dart';
import 'package:rppay/features/drawer/domain/entities/drawer_item_entity.dart';

void main() {
  group('DrawerRepositoryImpl', () {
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
  });
}
