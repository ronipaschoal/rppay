import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/environment/build_environment.dart';
import 'package:rppay/core/network/api_client.dart';

void main() {
  group('BuildEnvironment.isDev', () {
    test('flavor dev é dev, qualquer que seja a API', () {
      expect(
        BuildEnvironment.isDev(
          flavor: 'dev',
          apiBaseUrl: ApiClient.developmentBaseUrl,
        ),
        isTrue,
      );
      expect(
        BuildEnvironment.isDev(flavor: 'dev', apiBaseUrl: 'http://127.0.0.1'),
        isTrue,
      );
    });

    test('flavor prod nunca é dev', () {
      expect(
        BuildEnvironment.isDev(
          flavor: 'prod',
          apiBaseUrl: ApiClient.developmentBaseUrl,
        ),
        isFalse,
      );
      expect(
        BuildEnvironment.isDev(
          flavor: 'prod',
          apiBaseUrl: ApiClient.productionBaseUrl,
        ),
        isFalse,
      );
    });

    test('sem flavor (web), é dev só com a API de dev', () {
      expect(
        BuildEnvironment.isDev(
          flavor: null,
          apiBaseUrl: ApiClient.developmentBaseUrl,
        ),
        isTrue,
      );
      expect(
        BuildEnvironment.isDev(
          flavor: null,
          apiBaseUrl: ApiClient.productionBaseUrl,
        ),
        isFalse,
      );
    });

    test('os testes rodam como produção (sem ferramentas de dev)', () {
      expect(BuildEnvironment.isDevBuild, isFalse);
      expect(BuildEnvironment.devToolsEnabled, isFalse);
    });
  });
}
