import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/network/api_client.dart';
import 'package:rppay/core/storage/secure_storage.dart';
import 'package:rppay/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:rppay/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:rppay/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/domain/entities/auth_user_entity.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _token = 'f' * 64;

final _session = {
  'token': _token,
  'expiresAt': '2027-01-25T12:00:00Z',
  'user': {'id': 1, 'name': 'Maria da Silva', 'email': 'maria@example.com'},
};

const _maria = AuthUserEntity(
  id: 1,
  name: 'Maria da Silva',
  email: 'maria@example.com',
);

http.Response _json(int status, Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Matcher _failure(
  AuthFailureType type,
  String message, [
  Map<String, String> fields = const {},
]) => throwsA(
  isA<AuthFailure>()
      .having((e) => e.type, 'type', type)
      .having((e) => e.message, 'message', message)
      .having((e) => e.fields, 'fields', fields),
);

void main() {
  late List<http.Request> requests;
  late AuthLocalDataSource local;

  /// Repositório com a API respondendo [handler] e o aparelho em memória.
  AuthRepositoryImpl repository(
    Future<http.Response> Function(http.Request) handler,
  ) {
    final client = MockClient((request) {
      requests.add(request);
      return handler(request);
    });
    return AuthRepositoryImpl(
      remote: AuthRemoteDataSource(
        api: ApiClient(client: client, baseUrl: 'https://api.test'),
      ),
      local: local,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    requests = [];
    local = AuthLocalDataSource(
      storage: SecureStorage(useSharedPreferences: true),
    );
  });

  group('login', () {
    test('sucesso devolve a sessão e a salva no aparelho', () async {
      final repo = repository((_) async => _json(200, _session));

      final session = await repo.login(
        email: 'maria@example.com',
        password: 'segredo-123',
      );

      expect(requests.single.url.path, '/auth/login');
      expect(jsonDecode(requests.single.body), {
        'email': 'maria@example.com',
        'password': 'segredo-123',
      });
      expect(session.token, _token);
      expect(
        (session.user.id, session.user.name, session.user.email),
        (_maria.id, _maria.name, _maria.email),
      );
      expect(await repo.getStoredSession(), session);
    });

    test('401 vira falha unauthorized com a mensagem da API', () async {
      final repo = repository(
        (_) async => _json(401, {'error': 'E-mail ou senha inválidos'}),
      );

      await expectLater(
        repo.login(email: 'a@b.com', password: 'x'),
        _failure(AuthFailureType.unauthorized, 'E-mail ou senha inválidos'),
      );
      expect(await repo.getStoredSession(), isNull);
    });

    test('429 vira falha tooManyRequests', () {
      final repo = repository(
        (_) async => _json(429, {
          'error': 'Muitas tentativas. Tente novamente mais tarde.',
        }),
      );

      expect(
        repo.login(email: 'a@b.com', password: 'x'),
        _failure(
          AuthFailureType.tooManyRequests,
          'Muitas tentativas. Tente novamente mais tarde.',
        ),
      );
    });

    test('sem internet vira falha network', () {
      final repo = repository((_) async => throw http.ClientException('x'));

      expect(
        repo.login(email: 'a@b.com', password: 'x'),
        _failure(AuthFailureType.network, 'Sem conexão com o servidor'),
      );
    });

    test('resposta 200 sem sessão vira falha server', () {
      final repo = repository((_) async => _json(200, {'ok': true}));

      expect(
        repo.login(email: 'a@b.com', password: 'x'),
        _failure(AuthFailureType.server, 'Resposta inesperada do servidor'),
      );
    });

    test('erro sem corpo usa uma mensagem com o status', () {
      final repo = repository((_) async => http.Response('', 500));

      expect(
        repo.login(email: 'a@b.com', password: 'x'),
        _failure(AuthFailureType.server, 'Erro 500 no servidor'),
      );
    });
  });

  group('register', () {
    test('201 devolve a sessão e a salva no aparelho', () async {
      final repo = repository((_) async => _json(201, _session));

      final session = await repo.register(
        name: 'Maria da Silva',
        email: 'maria@example.com',
        password: 'segredo-123',
      );

      expect(requests.single.url.path, '/auth/register');
      expect(jsonDecode(requests.single.body), {
        'name': 'Maria da Silva',
        'email': 'maria@example.com',
        'password': 'segredo-123',
      });
      expect(await repo.getStoredSession(), session);
    });

    test('422 traz os erros por campo', () {
      final repo = repository(
        (_) async => _json(422, {
          'error': 'Dados inválidos',
          'fields': {
            'name': 'Informe um nome de 2 a 100 caracteres',
            'password': 'A senha deve ter ao menos 10 caracteres',
          },
        }),
      );

      expect(
        repo.register(name: 'M', email: 'm@x.com', password: 'curta'),
        _failure(AuthFailureType.invalidInput, 'Dados inválidos', {
          'name': 'Informe um nome de 2 a 100 caracteres',
          'password': 'A senha deve ter ao menos 10 caracteres',
        }),
      );
    });

    test('409 vira emailTaken com o erro no campo e-mail', () {
      final repo = repository(
        (_) async => _json(409, {
          'error': 'Já existe uma conta com este e-mail',
          'fields': {'email': 'Já existe uma conta com este e-mail'},
        }),
      );

      expect(
        repo.register(name: 'Maria', email: 'm@x.com', password: 'x' * 10),
        _failure(
          AuthFailureType.emailTaken,
          'Já existe uma conta com este e-mail',
          {'email': 'Já existe uma conta com este e-mail'},
        ),
      );
    });
  });

  group('fetchCurrentUser', () {
    Future<void> storeSession() async {
      final repo = repository((_) async => _json(200, _session));
      await repo.login(email: 'maria@example.com', password: 'x');
      requests.clear();
    }

    test('manda o token e atualiza o usuário salvo', () async {
      await storeSession();
      final repo = repository(
        (_) async => _json(200, {
          'user': {
            'id': 1,
            'name': 'Maria Souza',
            'email': 'maria@example.com',
          },
        }),
      );

      final user = await repo.fetchCurrentUser();

      expect(requests.single.url.path, '/auth/me');
      expect(requests.single.headers['Authorization'], 'Bearer $_token');
      expect(user.name, 'Maria Souza');
      final stored = await repo.getStoredSession();
      expect(stored?.user.name, 'Maria Souza');
      expect(stored?.token, _token);
    });

    test('401 apaga a sessão salva', () async {
      await storeSession();
      final repo = repository(
        (_) async => _json(401, {'error': 'Sessão expirada. Entre novamente.'}),
      );

      await expectLater(
        repo.fetchCurrentUser(),
        _failure(
          AuthFailureType.unauthorized,
          'Sessão expirada. Entre novamente.',
        ),
      );
      expect(await repo.getStoredSession(), isNull);
    });

    test('sem internet mantém a sessão salva', () async {
      await storeSession();
      final repo = repository((_) async => throw http.ClientException('x'));

      await expectLater(
        repo.fetchCurrentUser(),
        _failure(AuthFailureType.network, 'Sem conexão com o servidor'),
      );
      expect(await repo.getStoredSession(), isNotNull);
    });

    test('sem sessão salva nem chama a API', () async {
      final repo = repository((_) async => _json(200, {}));

      await expectLater(
        repo.fetchCurrentUser(),
        _failure(AuthFailureType.unauthorized, 'Não autenticado'),
      );
      expect(requests, isEmpty);
    });
  });

  group('logout', () {
    test('encerra o token na API e apaga a sessão', () async {
      final repo = repository(
        (request) async => request.url.path == '/auth/login'
            ? _json(200, _session)
            : http.Response('', 204),
      );
      await repo.login(email: 'maria@example.com', password: 'x');

      await repo.logout();

      expect(requests.last.url.path, '/auth/logout');
      expect(requests.last.method, 'POST');
      expect(requests.last.headers['Authorization'], 'Bearer $_token');
      expect(await repo.getStoredSession(), isNull);
    });

    test('sem internet, apaga a sessão mesmo assim', () async {
      var online = true;
      final repo = repository((_) async {
        if (!online) throw http.ClientException('x');
        return _json(200, _session);
      });
      await repo.login(email: 'maria@example.com', password: 'x');
      online = false;

      await repo.logout();

      expect(await repo.getStoredSession(), isNull);
    });
  });

  group('deleteAccount', () {
    /// Já logado; depois do login, a API responde [handler].
    Future<AuthRepositoryImpl> loggedIn(
      Future<http.Response> Function(http.Request) handler,
    ) async {
      final repo = repository(
        (request) async => request.url.path == '/auth/login'
            ? _json(200, _session)
            : handler(request),
      );
      await repo.login(email: 'maria@example.com', password: 'x');
      return repo;
    }

    test(
      '204 manda DELETE /auth/me com token e senha e apaga a sessão',
      () async {
        final repo = await loggedIn((_) async => http.Response('', 204));

        await repo.deleteAccount(password: 'senha-do-app-1');

        final request = requests.last;
        expect(request.method, 'DELETE');
        expect(request.url.path, '/auth/me');
        expect(request.headers['Authorization'], 'Bearer $_token');
        expect(jsonDecode(request.body), {'password': 'senha-do-app-1'});
        expect(await repo.getStoredSession(), isNull);
      },
    );

    test('403 vira wrongPassword e mantém a sessão', () async {
      final repo = await loggedIn(
        (_) async => _json(403, {
          'error': 'Senha incorreta',
          'fields': {'password': 'Senha incorreta'},
        }),
      );

      await expectLater(
        repo.deleteAccount(password: 'errada'),
        _failure(AuthFailureType.wrongPassword, 'Senha incorreta', {
          'password': 'Senha incorreta',
        }),
      );
      expect(await repo.getStoredSession(), isNotNull);
    });

    test('429 vira tooManyRequests e mantém a sessão', () async {
      final repo = await loggedIn(
        (_) async => _json(429, {'error': 'Muitas tentativas de senha.'}),
      );

      await expectLater(
        repo.deleteAccount(password: 'x'),
        _failure(
          AuthFailureType.tooManyRequests,
          'Muitas tentativas de senha.',
        ),
      );
      expect(await repo.getStoredSession(), isNotNull);
    });

    test('401 apaga a sessão salva', () async {
      final repo = await loggedIn(
        (_) async => _json(401, {'error': 'Sessão expirada. Entre novamente.'}),
      );

      await expectLater(
        repo.deleteAccount(password: 'x'),
        _failure(
          AuthFailureType.unauthorized,
          'Sessão expirada. Entre novamente.',
        ),
      );
      expect(await repo.getStoredSession(), isNull);
    });

    test('sem internet vira network e mantém a sessão', () async {
      final repo = await loggedIn((_) async => throw http.ClientException('x'));

      await expectLater(
        repo.deleteAccount(password: 'x'),
        _failure(AuthFailureType.network, 'Sem conexão com o servidor'),
      );
      expect(await repo.getStoredSession(), isNotNull);
    });

    test('sem sessão salva nem chama a API', () async {
      final repo = repository((_) async => http.Response('', 204));

      await expectLater(
        repo.deleteAccount(password: 'x'),
        _failure(AuthFailureType.unauthorized, 'Não autenticado'),
      );
      expect(requests, isEmpty);
    });
  });

  test('sessão salva corrompida é ignorada', () async {
    SharedPreferences.setMockInitialValues({'secure:auth.session': '{'});
    final repo = repository((_) async => _json(200, {}));

    expect(await repo.getStoredSession(), isNull);
  });
}
