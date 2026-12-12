import 'dart:convert';

import 'package:http/http.dart' as http;

/// Falha ao falar com a API: rede, status de erro ou resposta inesperada.
class ApiException implements Exception {
  final String message;

  const ApiException(this.message);

  @override
  String toString() => message;
}

/// Cliente da API do RP Pay (`rppay_api`).
class ApiClient {
  /// Endereço da API. Para apontar para outra (ex.: local), rode com
  /// `--dart-define=API_BASE_URL=http://127.0.0.1:8000`.
  static const defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.rppay.ronipaschoal.com.br',
  );

  static const _timeout = Duration(seconds: 15);

  final http.Client? _client;
  final String baseUrl;

  /// Sem [client], cada chamada usa o `http.Client()` padrão (que os testes
  /// podem trocar com `http.runWithClient`).
  ApiClient({this._client, this.baseUrl = defaultBaseUrl});

  /// GET de uma rota que responde uma lista de objetos JSON.
  Future<List<Map<String, dynamic>>> getList(String path) async {
    final client = _client ?? http.Client();
    try {
      final response = await client
          .get(Uri.parse('$baseUrl$path'))
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw ApiException('Erro ${response.statusCode} ao acessar $path');
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! List) {
        throw ApiException('Resposta inesperada de $path');
      }
      return body.whereType<Map<String, dynamic>>().toList();
    } on ApiException {
      rethrow;
    } on FormatException {
      throw ApiException('Resposta inválida de $path');
    } catch (_) {
      throw const ApiException('Sem conexão com o servidor');
    } finally {
      if (_client == null) client.close();
    }
  }
}
