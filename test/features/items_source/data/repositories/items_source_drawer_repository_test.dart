import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/network/api_client.dart';
import 'package:rppay/core/preview/preview_mode.dart';
import 'package:rppay/features/items_source/data/repositories/items_source_drawer_repository.dart';
import 'package:rppay/features/items_source/domain/entities/items_source.dart';
import 'package:rppay/features/items_source/domain/entities/items_source_failures.dart';
import 'package:rppay/features/drawer/data/repositories/drawer_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/fake_items_source.dart';

const _devApi = 'https://dev.example.com';

List<Map<String, dynamic>> _menus(String label) => [
  {
    'kind': 'item',
    'label': label,
    'icon': 'home',
    'action': 'snackbar',
    'actionValue': 'oi',
  },
];

void main() {
  late List<Uri> calls;
  late http.Response Function(Uri url) respond;
  late FakeItemsSourceRepository source;

  ItemsSourceDrawerRepository build() {
    final client = MockClient((request) async {
      calls.add(request.url);
      return respond(request.url);
    });
    return ItemsSourceDrawerRepository(
      source: source,
      dev: DrawerRepositoryImpl(
        api: ApiClient(client: client, baseUrl: _devApi),
      ),
      productionApi: ApiClient(
        client: client,
        baseUrl: ApiClient.productionBaseUrl,
      ),
    );
  }

  http.Response json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calls = [];
    source = FakeItemsSourceRepository();
    respond = (url) => json(
      _menus(switch ((url.host, url.queryParameters['preview'])) {
        ('dev.example.com', _) => 'Dev',
        (_, null) => 'Prod',
        (_, final token) => 'Draft $token',
      }),
    );
  });

  Future<String> firstLabel(Future<List<dynamic>?> menus) async =>
      ((await menus)!.first as dynamic).label as String;

  test('dev usa a API e o cache de dev', () async {
    final repository = build();

    expect(await firstLabel(repository.getItems()), 'Dev');
    expect(await firstLabel(repository.getCachedItems()), 'Dev');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('cache:drawer-items'), isNotNull);
    expect(prefs.getString('cache:prod:drawer-items'), isNull);
  });

  test('prod usa a API de produção e um cache separado', () async {
    source.source = ItemsSource.prod;
    final repository = build();

    expect(await firstLabel(repository.getItems()), 'Prod');
    expect(
      calls.single.toString(),
      '${ApiClient.productionBaseUrl}/drawer-items',
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('cache:drawer-items'), isNull);
    expect(prefs.getString('cache:prod:drawer-items'), isNotNull);
    expect(await firstLabel(repository.getCachedItems()), 'Prod');
  });

  test('draft pede o rascunho com o token e não usa cache', () async {
    source
      ..source = ItemsSource.draft
      ..adminSession = true;
    final repository = build();

    expect(await firstLabel(repository.getItems()), 'Draft preview-1');
    expect(await repository.getCachedItems(), isNull);
    // O cache não gera token.
    expect(source.previewCalls, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((k) => k.startsWith('cache:')), isEmpty);
  });

  test('draft com token recusado (401) renova uma vez e repete', () async {
    source
      ..source = ItemsSource.draft
      ..adminSession = true
      ..previewTokens = ['velho', 'novo'];
    respond = (url) => url.queryParameters['preview'] == 'velho'
        ? json({'error': 'Pré-visualização expirada'}, 401)
        : json(_menus('Draft ${url.queryParameters['preview']}'));

    expect(await firstLabel(build().getItems()), 'Draft novo');
    expect(source.renewCalls, 1);
  });

  test('draft sem sessão de admin avisa para entrar de novo', () async {
    source.source = ItemsSource.draft;

    await expectLater(
      build().getItems(),
      throwsA(
        isA<PreviewExpiredException>().having(
          (e) => e.message,
          'message',
          AdminSessionExpiredException.text,
        ),
      ),
    );
    expect(calls, isEmpty);
  });
}
