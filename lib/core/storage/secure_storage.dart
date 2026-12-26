import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guarda textos sensíveis (ex.: o token da sessão) no aparelho.
///
/// No Android/iOS usa o armazenamento seguro do sistema (Keystore/Keychain,
/// via `flutter_secure_storage`). No web não existe um cofre de verdade (o
/// `flutter_secure_storage` também guardaria no `localStorage`), então usa o
/// `shared_preferences`, que evita a dependência do WebCrypto.
///
/// Falhas de leitura/escrita nunca sobem: sem armazenamento o usuário só
/// precisa entrar de novo na próxima abertura.
class SecureStorage {
  static const _prefix = 'secure:';

  final FlutterSecureStorage _secure;
  final bool _useSharedPreferences;

  SecureStorage({FlutterSecureStorage? secure, bool? useSharedPreferences})
    : _secure = secure ?? const FlutterSecureStorage(),
      _useSharedPreferences = useSharedPreferences ?? kIsWeb;

  /// Valor salvo em [key]; `null` se não houver ou a leitura falhar.
  Future<String?> read(String key) async {
    try {
      if (_useSharedPreferences) {
        final prefs = await SharedPreferences.getInstance();
        return prefs.getString('$_prefix$key');
      }
      return await _secure.read(key: key);
    } catch (_) {
      return null;
    }
  }

  /// Salva [value] em [key], substituindo o anterior.
  Future<void> write(String key, String value) async {
    try {
      if (_useSharedPreferences) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('$_prefix$key', value);
      } else {
        await _secure.write(key: key, value: value);
      }
    } catch (_) {
      // Sem armazenamento, a sessão vale só enquanto o app estiver aberto.
    }
  }

  /// Apaga o valor de [key].
  Future<void> delete(String key) async {
    try {
      if (_useSharedPreferences) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('$_prefix$key');
      } else {
        await _secure.delete(key: key);
      }
    } catch (_) {
      // Nada salvo (ou nada a fazer): segue como se tivesse apagado.
    }
  }
}
