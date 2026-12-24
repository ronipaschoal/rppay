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
}
