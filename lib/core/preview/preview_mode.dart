import 'package:flutter/foundation.dart';

import '../network/api_client.dart';

/// Pré-visualização do rascunho, usada pelo simulador do `rppay_admin`: ele
/// abre o app (na web) com `?preview=<token>` na url. Nesse modo, os menus
/// e os itens do drawer vêm da versão em rascunho da API e o cache offline
/// não é lido nem gravado (o rascunho nunca vaza para o cache normal).
class PreviewMode {
  /// Token da url da página, lido uma vez na abertura; `null` fora da web ou
  /// sem o parâmetro.
  static final String? token = kIsWeb ? fromUri(Uri.base) : null;

  /// `preview` da query de [uri]; `null` se ausente ou vazio.
  static String? fromUri(Uri uri) {
    final value = uri.queryParameters['preview'];
    return value == null || value.isEmpty ? null : value;
  }

  /// [path] com `?preview=<token>` (codificado), ou só [path] sem token.
  static String withToken(String path, String? token) =>
      token == null ? path : '$path?preview=${Uri.encodeQueryComponent(token)}';
}

/// O token de pré-visualização venceu ou é inválido (a API respondeu 401).
/// Os cubits de menus e drawer mostram a [message] como está.
class PreviewExpiredException extends ApiException {
  static const text = 'Pré-visualização expirada — recarregue o simulador';

  const PreviewExpiredException([super.message = text]);
}
