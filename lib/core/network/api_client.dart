import 'dart:convert';

import 'package:http/http.dart' as http;

/// Falha ao falar com a API: rede, status de erro ou resposta inesperada.
class ApiException implements Exception {
  final String message;

  /// Status HTTP da resposta, quando o erro veio da API.
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Resposta de uma chamada com corpo JSON: o status e o objeto do corpo
/// (vazio quando não há corpo ou ele não é um objeto, ex.: 204).
class ApiResponse {
  final int statusCode;
  final Map<String, dynamic> body;

  const ApiResponse(this.statusCode, this.body);
}

/// Cliente da API do RP Pay (`rppay_api`).
class ApiClient {
  /// API de produção.
  static const productionBaseUrl = 'https://api.rppay.ronipaschoal.com.br';

  /// API de desenvolvimento (usada pelo build dev, via `--dart-define`).
  static const developmentBaseUrl = 'https://dev.api.rppay.ronipaschoal.com.br';

  /// Endereço da API. Para apontar para outra (ex.: local), rode com
  /// `--dart-define=API_BASE_URL=http://127.0.0.1:8000`.
  static const defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: productionBaseUrl,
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
        throw ApiException(
          'Erro ${response.statusCode} ao acessar $path',
          statusCode: response.statusCode,
        );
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

  /// POST com corpo JSON. Não trata o status: quem chama decide o que cada
  /// um significa. Só falhas de rede viram [ApiException]. [headers] vão
  /// junto (ex.: `Idempotency-Key`).
  Future<ApiResponse> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Map<String, String> headers = const {},
  }) => _send('POST', path, body: body, token: token, headers: headers);

  /// GET de uma rota que responde um objeto JSON, com o mesmo tratamento de
  /// [post].
  Future<ApiResponse> get(String path, {String? token}) =>
      _send('GET', path, token: token);

  /// DELETE com corpo JSON opcional, com o mesmo tratamento de [post].
  Future<ApiResponse> delete(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) => _send('DELETE', path, body: body, token: token);

  Future<ApiResponse> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
    Map<String, String> headers = const {},
  }) async {
    final client = _client ?? http.Client();
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'))
        ..headers.addAll(headers)
        ..headers['Accept'] = 'application/json';
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json; charset=utf-8';
        request.bodyBytes = utf8.encode(jsonEncode(body));
      }
      final response = await http.Response.fromStream(
        await client.send(request).timeout(_timeout),
      ).timeout(_timeout);
      return ApiResponse(response.statusCode, _decodeObject(response));
    } catch (_) {
      throw const ApiException('Sem conexão com o servidor');
    } finally {
      if (_client == null) client.close();
    }
  }

  /// Corpo como objeto JSON; vazio se não houver ou não for um objeto.
  static Map<String, dynamic> _decodeObject(http.Response response) {
    if (response.bodyBytes.isEmpty) return const {};
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : const {};
    } on FormatException {
      return const {};
    }
  }
}
