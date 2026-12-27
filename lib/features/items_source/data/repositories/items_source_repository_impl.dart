import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../domain/entities/items_source.dart';
import '../../domain/entities/items_source_failures.dart';
import '../../domain/repositories/items_source_repository.dart';

/// Só existe no build dev. A origem fica no `shared_preferences`; o token do
/// admin de produção, no [SecureStorage] (a senha nunca é guardada); o token
/// de pré-visualização (1 hora), só na memória.
class ItemsSourceRepositoryImpl implements ItemsSourceRepository {
  static const sourceKey = 'dev:items-source';
  static const adminSessionKey = 'dev:prod-admin-session';

  /// Renova o token de pré-visualização quando falta menos que isto.
  static const renewBefore = Duration(minutes: 5);

  final ApiClient _api;
  final SecureStorage _storage;
  final DateTime Function() _now;
  final bool _isWeb;

  ItemsSourceRepositoryImpl({
    ApiClient? api,
    SecureStorage? storage,
    DateTime Function()? now,
    bool? isWeb,
  }) : _api = api ?? ApiClient(baseUrl: ApiClient.productionBaseUrl),
       _storage = storage ?? SecureStorage(),
       _now = now ?? DateTime.now,
       _isWeb = isWeb ?? kIsWeb;

  ItemsSource? _source;
  _Token? _admin;
  bool _adminLoaded = false;
  _Token? _preview;
  final _expired = StreamController<void>.broadcast();

  @override
  Stream<void> get adminSessionExpired => _expired.stream;

  @override
  Future<ItemsSource> getSource() async {
    if (_source case final source?) return source;
    try {
      final prefs = await SharedPreferences.getInstance();
      return _source =
          ItemsSource.byName(prefs.getString(sourceKey)) ?? ItemsSource.dev;
    } catch (_) {
      return ItemsSource.dev;
    }
  }

  @override
  Future<void> saveSource(ItemsSource source) async {
    _source = source;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(sourceKey, source.name);
    } catch (_) {
      // Sem salvar, a escolha vale só até fechar o app.
    }
  }

  @override
  Future<bool> hasAdminSession() async => await _validAdmin() != null;

  @override
  Future<void> loginAdmin({
    required String username,
    required String password,
  }) async {
    final ApiResponse response;
    try {
      response = await _api.post(
        '/admin/login',
        body: {'username': username, 'password': password},
      );
    } on ApiException {
      throw AdminLoginFailure(
        _isWeb
            ? 'Sem acesso ao admin de produção. No navegador, a API de '
                  'produção só aceita o login de admin vindo do painel '
                  '(CORS): use o app Android dev.'
            : 'Sem conexão com o servidor',
      );
    }
    final token = response.statusCode == 200
        ? _Token.fromJson(response.body)
        : null;
    if (token == null) {
      throw AdminLoginFailure(_loginError(response));
    }
    _admin = token;
    _adminLoaded = true;
    _preview = null;
    await _storage.write(adminSessionKey, jsonEncode(token.toJson()));
  }

  static String _loginError(ApiResponse response) {
    final error = response.body['error'];
    final apiMessage = error is String && error.isNotEmpty ? error : null;
    return switch (response.statusCode) {
      200 => 'Resposta inesperada do admin de produção',
      401 => apiMessage ?? 'Usuário ou senha inválidos',
      422 => apiMessage ?? 'Informe usuário e senha',
      429 => apiMessage ?? 'Muitas tentativas. Tente novamente mais tarde.',
      final status => 'Erro $status ao entrar no admin de produção',
    };
  }

  @override
  Future<void> logoutAdmin() async {
    final admin = await _validAdmin();
    await _clearAdmin();
    if (admin == null) return;
    try {
      await _api.post('/admin/logout', token: admin.value);
    } on ApiException {
      // O token some do aparelho de qualquer jeito; na API ele vence sozinho.
    }
  }

  @override
  Future<String> previewToken({bool renew = false}) async {
    final current = _preview;
    if (!renew && current != null && !_nearExpiry(current)) {
      return current.value;
    }
    // Menus e drawer pedem juntos: um token novo só (o que está sendo
    // gerado já serve como renovado).
    return _creatingPreview ??= _createPreviewToken().whenComplete(
      () => _creatingPreview = null,
    );
  }

  Future<String>? _creatingPreview;

  Future<String> _createPreviewToken() async {
    final admin = await _validAdmin();
    if (admin == null) return _adminExpired();

    final response = await _api.post(
      '/admin/preview-token',
      token: admin.value,
    );
    if (response.statusCode == 401) return _adminExpired();
    final token = response.statusCode == 200 || response.statusCode == 201
        ? _Token.fromJson(response.body)
        : null;
    if (token == null) {
      throw ApiException(
        'Erro ${response.statusCode} ao gerar o token de pré-visualização',
        statusCode: response.statusCode,
      );
    }
    _preview = token;
    return token.value;
  }

  Future<Never> _adminExpired() async {
    await _clearAdmin();
    _expired.add(null);
    throw const AdminSessionExpiredException();
  }

  Future<void> _clearAdmin() async {
    _admin = null;
    _adminLoaded = true;
    _preview = null;
    await _storage.delete(adminSessionKey);
  }

  /// Sessão de admin salva e dentro da validade; `null` se não houver.
  Future<_Token?> _validAdmin() async {
    if (!_adminLoaded) {
      _adminLoaded = true;
      final raw = await _storage.read(adminSessionKey);
      try {
        final decoded = raw == null ? null : jsonDecode(raw);
        _admin = decoded is Map<String, dynamic>
            ? _Token.fromJson(decoded)
            : null;
      } on FormatException {
        _admin = null;
      }
    }
    final admin = _admin;
    return admin != null && admin.expiresAt.isAfter(_now()) ? admin : null;
  }

  bool _nearExpiry(_Token token) =>
      !token.expiresAt.isAfter(_now().add(renewBefore));
}

/// Token com validade, como a API devolve: `{token, expiresAt}`.
class _Token {
  final String value;
  final DateTime expiresAt;

  const _Token(this.value, this.expiresAt);

  static _Token? fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    final expiresAt = json['expiresAt'];
    final parsed = expiresAt is String ? DateTime.tryParse(expiresAt) : null;
    if (token is! String || token.isEmpty || parsed == null) return null;
    return _Token(token, parsed);
  }

  Map<String, dynamic> toJson() => {
    'token': value,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
  };
}
