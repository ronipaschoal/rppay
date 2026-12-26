import 'dart:convert';

import '../../../../core/storage/secure_storage.dart';
import '../models/auth_session_model.dart';

/// Sessão (token, validade e usuário) salva no armazenamento seguro do
/// aparelho.
class AuthLocalDataSource {
  static const _key = 'auth.session';

  final SecureStorage _storage;

  AuthLocalDataSource({SecureStorage? storage})
    : _storage = storage ?? SecureStorage();

  /// Sessão salva; `null` se não houver ou estiver corrompida.
  Future<AuthSessionModel?> read() async {
    final raw = await _storage.read(_key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return AuthSessionModel.fromJson(decoded);
    } on FormatException {
      return null;
    }
  }

  Future<void> write(AuthSessionModel session) =>
      _storage.write(_key, jsonEncode(session.toJson()));

  Future<void> clear() => _storage.delete(_key);
}
