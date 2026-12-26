import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/preview/preview_mode.dart';

void main() {
  group('PreviewMode', () {
    test('fromUri lê o parâmetro preview da url', () {
      expect(
        PreviewMode.fromUri(Uri.parse('https://app.test/?preview=abc#/home')),
        'abc',
      );
      expect(PreviewMode.fromUri(Uri.parse('https://app.test/?a=1')), isNull);
      expect(
        PreviewMode.fromUri(Uri.parse('https://app.test/?preview=')),
        isNull,
      );
    });

    test('fora da web não há pré-visualização', () {
      expect(PreviewMode.token, isNull);
    });

    test('withToken acrescenta o token codificado', () {
      expect(PreviewMode.withToken('/menus', null), '/menus');
      expect(
        PreviewMode.withToken('/menus', 'a b&c'),
        '/menus?preview=a+b%26c',
      );
    });
  });
}
