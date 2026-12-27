import 'package:flutter/services.dart';

import '../network/api_client.dart';
import '../preview/preview_mode.dart';

/// Em que build o app está rodando.
class BuildEnvironment {
  /// Se é um build de desenvolvimento (ver [isDev]). Constante de
  /// compilação: no build de produção é `false` e o código só de dev fica de
  /// fora.
  static const bool isDevBuild =
      appFlavor == 'dev' ||
      (appFlavor == null &&
          ApiClient.defaultBaseUrl == ApiClient.developmentBaseUrl);

  /// Se as ferramentas de dev (selo da origem dos itens) aparecem: só no
  /// build dev e fora do simulador do admin (que abre o app com
  /// `?preview=`, e deve mostrar exatamente o rascunho de dev).
  static bool get devToolsEnabled => isDevBuild && PreviewMode.token == null;

  /// Regra de [isDevBuild], com as entradas explícitas (para os testes): o
  /// flavor Android `dev`; ou, sem flavor (web, iOS, desktop), a API de
  /// desenvolvimento no `--dart-define=API_BASE_URL`. O flavor `prod` nunca é
  /// dev, qualquer que seja a API.
  static bool isDev({required String? flavor, required String apiBaseUrl}) =>
      flavor == 'dev' ||
      (flavor == null && apiBaseUrl == ApiClient.developmentBaseUrl);
}
