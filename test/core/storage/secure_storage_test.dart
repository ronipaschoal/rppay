import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/storage/secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  group('SecureStorage', () {
    test('fora do web usa o armazenamento seguro', () async {
      final storage = SecureStorage(useSharedPreferences: false);

      await storage.write('token', 'abc');

      expect(await storage.read('token'), 'abc');
      expect(await const FlutterSecureStorage().read(key: 'token'), 'abc');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);

      await storage.delete('token');
      expect(await storage.read('token'), isNull);
    });

    test('no web usa o shared_preferences', () async {
      final storage = SecureStorage(useSharedPreferences: true);

      await storage.write('token', 'abc');

      expect(await storage.read('token'), 'abc');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('secure:token'), 'abc');

      await storage.delete('token');
      expect(await storage.read('token'), isNull);
    });
  });
}
