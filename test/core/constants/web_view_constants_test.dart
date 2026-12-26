import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/constants/web_view_constants.dart';

void main() {
  test('o zoom de texto das webviews do Android é fixo em 100%', () {
    // Sem isso a WebView usa a escala de fonte do sistema e as páginas
    // Flutter web deixam de desenhar textos e ícones.
    expect(WebViewConstants.androidTextZoom, 100);
  });
}
