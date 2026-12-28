import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/core/network/api_client.dart';

ApiClient _api(MockClientHandler handler) =>
    ApiClient(client: MockClient(handler), baseUrl: 'https://api.test');

Matcher _apiError(String message) =>
    throwsA(isA<ApiException>().having((e) => e.message, 'message', message));

void main() {
  group('ApiClient.getList', () {
    test('devolve os objetos da lista, decodificando UTF-8', () async {
      final api = _api(
        (_) async => http.Response.bytes(
          utf8.encode(
            jsonEncode([
              {'label': 'Área Pix'},
              'não é objeto',
            ]),
          ),
          200,
        ),
      );

      expect(await api.getList('/x'), [
        {'label': 'Área Pix'},
      ]);
    });

    test('status diferente de 200 vira ApiException', () {
      final api = _api((_) async => http.Response('', 503));
      expect(api.getList('/x'), _apiError('Erro 503 ao acessar /x'));
    });

    test('resposta que não é lista vira ApiException', () {
      final api = _api((_) async => http.Response('{"a": 1}', 200));
      expect(api.getList('/x'), _apiError('Resposta inesperada de /x'));
    });

    test('JSON inválido vira ApiException', () {
      final api = _api((_) async => http.Response('<html>', 200));
      expect(api.getList('/x'), _apiError('Resposta inválida de /x'));
    });

    test('falha de rede vira ApiException', () {
      final api = _api((_) async => throw http.ClientException('offline'));
      expect(api.getList('/x'), _apiError('Sem conexão com o servidor'));
    });
  });

  group('ApiClient.post/get/delete', () {
    test('post envia JSON com o token e devolve status e corpo', () async {
      late http.Request sent;
      final api = _api((request) async {
        sent = request;
        return http.Response.bytes(
          utf8.encode(jsonEncode({'name': 'Área'})),
          201,
        );
      });

      final response = await api.post(
        '/auth/register',
        body: {'name': 'Área'},
        token: 'abc',
      );

      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://api.test/auth/register');
      expect(sent.headers['Authorization'], 'Bearer abc');
      expect(sent.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(sent.body), {'name': 'Área'});
      expect(response.statusCode, 201);
      expect(response.body, {'name': 'Área'});
    });

    test('post manda os headers extras (ex.: Idempotency-Key)', () async {
      late http.Request sent;
      final api = _api((request) async {
        sent = request;
        return http.Response('{}', 201);
      });

      await api.post(
        '/account/deposits',
        body: {'amountCents': 100},
        token: 'abc',
        headers: {'Idempotency-Key': 'chave-1'},
      );

      expect(sent.headers['Idempotency-Key'], 'chave-1');
      expect(sent.headers['Authorization'], 'Bearer abc');
    });

    test('get sem token não manda Authorization', () async {
      late http.Request sent;
      final api = _api((request) async {
        sent = request;
        return http.Response('{"user": {}}', 200);
      });

      final response = await api.get('/auth/me');

      expect(sent.method, 'GET');
      expect(sent.headers.containsKey('Authorization'), isFalse);
      expect(response.body, {'user': <String, dynamic>{}});
    });

    test(
      'delete envia o corpo JSON com o token; 204 vira mapa vazio',
      () async {
        late http.Request sent;
        final api = _api((request) async {
          sent = request;
          return http.Response('', 204);
        });

        final response = await api.delete(
          '/auth/me',
          token: 'abc',
          body: {'password': 'segredo'},
        );

        expect(sent.method, 'DELETE');
        expect(sent.url.toString(), 'https://api.test/auth/me');
        expect(sent.headers['Authorization'], 'Bearer abc');
        expect(jsonDecode(sent.body), {'password': 'segredo'});
        expect(response.statusCode, 204);
        expect(response.body, isEmpty);
      },
    );

    test('status de erro não lança: devolve o corpo do erro', () async {
      final api = _api((_) async => http.Response('{"error": "x"}', 401));

      final response = await api.post('/auth/login');

      expect(response.statusCode, 401);
      expect(response.body, {'error': 'x'});
    });

    test('corpo vazio ou que não é objeto vira mapa vazio', () async {
      final empty = _api((_) async => http.Response('', 204));
      final html = _api((_) async => http.Response('<html>', 500));

      expect((await empty.post('/auth/logout')).body, isEmpty);
      expect((await html.get('/x')).body, isEmpty);
    });

    test('falha de rede vira ApiException', () {
      final api = _api((_) async => throw http.ClientException('offline'));
      expect(api.post('/x'), _apiError('Sem conexão com o servidor'));
    });
  });
}
