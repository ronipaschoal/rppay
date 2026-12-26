class WebViewConstants {
  /// Hosts que as webviews do app podem abrir (`*.` = qualquer subdomínio).
  /// Segunda linha de defesa caso a API envie uma url inesperada.
  static const List<String> allowedHosts = ['webview.ronipaschoal.com.br'];

  /// Zoom de texto fixo (em %) nas webviews do Android. Sem ele a WebView
  /// aplica o tamanho de fonte do sistema (ex.: 85%) à página, e as páginas
  /// Flutter web deixavam de desenhar textos e ícones (só as formas
  /// apareciam). O tamanho de fonte do usuário já vale para o app nativo.
  static const int androidTextZoom = 100;
}
