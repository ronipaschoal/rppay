import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/network/api_client.dart';
import 'package:rppay/core/preview/preview_mode.dart';
import 'package:rppay/features/items_source/data/repositories/items_source_navigation_repository.dart';
import 'package:rppay/features/items_source/domain/entities/items_source.dart';
import 'package:rppay/features/items_source/domain/entities/items_source_failures.dart';
import 'package:rppay/features/navigation/data/repositories/navigation_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/fake_items_source.dart';

const _devApi = 'https://dev.example.com';

List<Map<String, dynamic>> _menus(String label) => [
  {'type': 'page', 'label': label, 'icon': 'home', 'route': 'home'},
  {'type': 'drawer', 'label': 'Menu', 'icon': 'menu'},
];

void main() {
  late List<Uri> calls;
  late http.Response Function(Uri url) respond;
  late FakeItemsSourceRepository source;

  ItemsSourceNavigationRepository build() {
    final client = MockClient((request) async {
      calls.add(request.url);
      return respond(request.url);
    });
    return ItemsSourceNavigationRepository(
      source: source,
      dev: NavigationRepositoryImpl(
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

    expect(await firstLabel(repository.getMenus()), 'Dev');
    expect(await firstLabel(repository.getCachedMenus()), 'Dev');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('cache:menus'), isNotNull);
    expect(prefs.getString('cache:prod:menus'), isNull);
  });

  test('prod usa a API de produção e um cache separado', () async {
    source.source = ItemsSource.prod;
    final repository = build();

    expect(await firstLabel(repository.getMenus()), 'Prod');
    expect(calls.single.toString(), '${ApiClient.productionBaseUrl}/menus');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('cache:menus'), isNull);
    expect(prefs.getString('cache:prod:menus'), isNotNull);
    expect(await firstLabel(repository.getCachedMenus()), 'Prod');
  });

  test('draft pede o rascunho com o token e não usa cache', () async {
    source
      ..source = ItemsSource.draft
      ..adminSession = true;
    final repository = build();

    expect(await firstLabel(repository.getMenus()), 'Draft preview-1');
    expect(await repository.getCachedMenus(), isNull);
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

    expect(await firstLabel(build().getMenus()), 'Draft novo');
    expect(source.renewCalls, 1);
  });

  test('draft sem sessão de admin avisa para entrar de novo', () async {
    source.source = ItemsSource.draft;

    await expectLater(
      build().getMenus(),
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
