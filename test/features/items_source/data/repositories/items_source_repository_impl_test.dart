import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/network/api_client.dart';
import 'package:rppay/core/storage/secure_storage.dart';
import 'package:rppay/features/items_source/data/repositories/items_source_repository_impl.dart';
import 'package:rppay/features/items_source/domain/entities/items_source.dart';
import 'package:rppay/features/items_source/domain/entities/items_source_failures.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

/// API de produção falsa: guarda as chamadas e responde com [handler].
class _Api {
  final requests = <http.Request>[];
  http.Response Function(http.Request request) handler;

  _Api(this.handler);

  ApiClient get client => ApiClient(
    client: MockClient((request) async {
      requests.add(request);
      return handler(request);
    }),
    baseUrl: ApiClient.productionBaseUrl,
  );

  List<String> get paths => [for (final r in requests) r.url.path];
}

void main() {
  final now = DateTime.utc(2026, 12, 27, 12);
  String at(Duration offset) => now.add(offset).toIso8601String();

  late _Api api;
  late SecureStorage storage;

  ItemsSourceRepositoryImpl build({bool isWeb = false}) =>
      ItemsSourceRepositoryImpl(
        api: api.client,
        storage: storage,
        now: () => now,
        isWeb: isWeb,
      );

  /// Admin válido por 12 h e tokens de pré-visualização numerados.
  http.Response okHandler(http.Request request) {
    var preview = 0;
    return switch (request.url.path) {
      '/admin/login' => _json({
        'token': 'admin-token',
        'expiresAt': at(const Duration(hours: 12)),
      }),
      '/admin/preview-token' => _json({
        'token': 'preview-${++preview}',
        'expiresAt': at(const Duration(hours: 1)),
      }, 201),
      '/admin/logout' => http.Response('', 204),
      _ => http.Response('', 404),
    };
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    storage = SecureStorage(useSharedPreferences: true);
    api = _Api(okHandler);
  });

  group('origem', () {
    test('sem escolha salva é dev', () async {
      expect(await build().getSource(), ItemsSource.dev);
    });

    test('a escolha fica salva no aparelho', () async {
      await build().saveSource(ItemsSource.prod);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ItemsSourceRepositoryImpl.sourceKey), 'prod');
      expect(await build().getSource(), ItemsSource.prod);
    });

    test('valor desconhecido volta para dev', () async {
      SharedPreferences.setMockInitialValues({
        ItemsSourceRepositoryImpl.sourceKey: 'outro',
      });
      expect(await build().getSource(), ItemsSource.dev);
    });
  });

  group('loginAdmin', () {
    test('chama POST /admin/login e guarda só o token', () async {
      final repository = build();

      await repository.loginAdmin(username: 'roni', password: 'senha-secreta');

      final request = api.requests.single;
      expect(request.method, 'POST');
      expect(request.url.toString(), startsWith(ApiClient.productionBaseUrl));
      expect(jsonDecode(request.body), {
        'username': 'roni',
        'password': 'senha-secreta',
      });
      expect(await repository.hasAdminSession(), isTrue);
      final stored = await storage.read(
        ItemsSourceRepositoryImpl.adminSessionKey,
      );
      expect(stored, contains('admin-token'));
      expect(stored, isNot(contains('senha-secreta')));
      // Outra instância (app reaberto) lê a sessão salva.
      expect(await build().hasAdminSession(), isTrue);
    });

    Future<String> failure(ItemsSourceRepositoryImpl repository) async {
      try {
        await repository.loginAdmin(username: 'roni', password: 'x');
      } on AdminLoginFailure catch (e) {
        return e.message;
      }
      fail('deveria falhar');
    }

    test('senha errada (401) mostra o erro da API', () async {
      api.handler = (_) => _json({'error': 'Usuário ou senha inválidos'}, 401);
      final repository = build();

      expect(await failure(repository), 'Usuário ou senha inválidos');
      expect(await repository.hasAdminSession(), isFalse);
    });

    test('muitas tentativas (429) avisa para esperar', () async {
      api.handler = (_) => http.Response('', 429);
      expect(
        await failure(build()),
        'Muitas tentativas. Tente novamente mais tarde.',
      );
    });

    test('outros status viram uma mensagem com o código', () async {
      api.handler = (_) => http.Response('', 500);
      expect(await failure(build()), 'Erro 500 ao entrar no admin de produção');
    });

    test('sem rede: no app, sem conexão; no web, explica o CORS', () async {
      api.handler = (_) => throw Exception('offline');
      expect(await failure(build()), 'Sem conexão com o servidor');
      expect(await failure(build(isWeb: true)), contains('CORS'));
    });
  });

  group('previewToken', () {
    Future<ItemsSourceRepositoryImpl> loggedIn() async {
      final repository = build();
      await repository.loginAdmin(username: 'roni', password: 'senha');
      api.requests.clear();
      return repository;
    }

    test('sem sessão de admin lança AdminSessionExpiredException', () async {
      final repository = build();
      final expired = expectLater(repository.adminSessionExpired, emits(null));

      await expectLater(
        repository.previewToken(),
        throwsA(isA<AdminSessionExpiredException>()),
      );
      await expired;
      expect(api.requests, isEmpty);
    });

    test('gera o token com o Bearer do admin e o reaproveita', () async {
      final repository = await loggedIn();

      expect(await repository.previewToken(), 'preview-1');
      expect(await repository.previewToken(), 'preview-1');

      expect(api.paths, ['/admin/preview-token']);
      expect(
        api.requests.single.headers['Authorization'],
        'Bearer admin-token',
      );
    });

    test('pedidos simultâneos geram um token só', () async {
      final repository = await loggedIn();

      final tokens = await Future.wait([
        repository.previewToken(),
        repository.previewToken(),
      ]);

      expect(tokens, ['preview-1', 'preview-1']);
      expect(api.paths, ['/admin/preview-token']);
    });

    test('renova quando pedido ou perto de vencer', () async {
      var count = 0;
      var expiresIn = const Duration(minutes: 3);
      api.handler = (request) => request.url.path == '/admin/login'
          ? okHandler(request)
          : _json({'token': 'preview-${++count}', 'expiresAt': at(expiresIn)});
      final repository = await loggedIn();

      expect(await repository.previewToken(), 'preview-1');
      // Vence em 3 min (< 5): gera outro.
      expect(await repository.previewToken(), 'preview-2');
      expiresIn = const Duration(hours: 1);
      expect(await repository.previewToken(), 'preview-3');
      expect(await repository.previewToken(), 'preview-3');
      expect(await repository.previewToken(renew: true), 'preview-4');
    });

    test('admin recusado (401) apaga a sessão e avisa', () async {
      final repository = await loggedIn();
      api.handler = (_) => _json({'error': 'Sessão expirada.'}, 401);
      final expired = expectLater(repository.adminSessionExpired, emits(null));

      await expectLater(
        repository.previewToken(),
        throwsA(isA<AdminSessionExpiredException>()),
      );
      await expired;
      expect(await repository.hasAdminSession(), isFalse);
      expect(
        await storage.read(ItemsSourceRepositoryImpl.adminSessionKey),
        isNull,
      );
    });

    test('sessão de admin vencida no aparelho não chama a API', () async {
      await storage.write(
        ItemsSourceRepositoryImpl.adminSessionKey,
        jsonEncode({
          'token': 'velho',
          'expiresAt': at(const Duration(minutes: -1)),
        }),
      );
      final repository = build();

      expect(await repository.hasAdminSession(), isFalse);
      await expectLater(
        repository.previewToken(),
        throwsA(isA<AdminSessionExpiredException>()),
      );
      expect(api.requests, isEmpty);
    });

    test('outros erros viram ApiException com o status', () async {
      final repository = await loggedIn();
      api.handler = (_) => http.Response('', 500);

      await expectLater(
        repository.previewToken(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 500)),
      );
      expect(await repository.hasAdminSession(), isTrue);
    });
  });

  test('logoutAdmin chama /admin/logout e apaga o token', () async {
    final repository = build();
    await repository.loginAdmin(username: 'roni', password: 'senha');

    await repository.logoutAdmin();

    expect(api.paths.last, '/admin/logout');
    expect(api.requests.last.headers['Authorization'], 'Bearer admin-token');
    expect(await repository.hasAdminSession(), isFalse);
    expect(
      await storage.read(ItemsSourceRepositoryImpl.adminSessionKey),
      isNull,
    );
  });

  test('logoutAdmin apaga o token mesmo se /admin/logout falhar e não muda a '
      'origem (quem troca é o cubit)', () async {
    final repository = build();
    await repository.saveSource(ItemsSource.draft);
    await repository.loginAdmin(username: 'roni', password: 'senha');
    api.handler = (_) => http.Response('', 500);

    await repository.logoutAdmin();

    expect(api.paths.last, '/admin/logout');
    expect(await repository.hasAdminSession(), isFalse);
    expect(
      await storage.read(ItemsSourceRepositoryImpl.adminSessionKey),
      isNull,
    );
    expect(await repository.getSource(), ItemsSource.draft);
  });
}
