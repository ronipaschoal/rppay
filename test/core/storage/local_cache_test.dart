import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/storage/local_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LocalCache', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('readList devolve o que writeList salvou', () async {
      final cache = LocalCache();

      await cache.writeList('menus', [
        {'label': 'Home', 'order': 1},
      ]);

      expect(await cache.readList('menus'), [
        {'label': 'Home', 'order': 1},
      ]);
    });

    test('readList é null para chave sem valor', () async {
      expect(await LocalCache().readList('menus'), isNull);
    });

    test('readList é null para valor corrompido ou que não é lista', () async {
      SharedPreferences.setMockInitialValues({
        'cache:menus': '{quebrado',
        'cache:drawer-items': '{"a": 1}',
      });

      expect(await LocalCache().readList('menus'), isNull);
      expect(await LocalCache().readList('drawer-items'), isNull);
    });

    test('namespace separa os caches', () async {
      await LocalCache().writeList('menus', [
        {'label': 'Dev'},
      ]);
      await const LocalCache(namespace: 'prod:').writeList('menus', [
        {'label': 'Prod'},
      ]);

      expect(await LocalCache().readList('menus'), [
        {'label': 'Dev'},
      ]);
      expect(await const LocalCache(namespace: 'prod:').readList('menus'), [
        {'label': 'Prod'},
      ]);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('cache:prod:menus'), isNotNull);
    });
  });
}
