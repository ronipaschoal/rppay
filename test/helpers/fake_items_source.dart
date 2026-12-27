import 'dart:async';

import 'package:rppay/features/items_source/domain/entities/items_source.dart';
import 'package:rppay/features/items_source/domain/entities/items_source_failures.dart';
import 'package:rppay/features/items_source/domain/repositories/items_source_repository.dart';

/// Origem dos itens em memória, para os testes do build dev. O login aceita
/// [validPassword]; [loginError] troca a resposta por uma falha.
class FakeItemsSourceRepository implements ItemsSourceRepository {
  ItemsSource source;
  bool adminSession;
  String validPassword;
  Object? loginError;

  /// Tokens de pré-visualização devolvidos, em ordem (o último se repete).
  List<String> previewTokens;

  int previewCalls = 0;
  int renewCalls = 0;
  int logoutCalls = 0;
  final loginCalls = <(String, String)>[];
  final _expired = StreamController<void>.broadcast();

  FakeItemsSourceRepository({
    this.source = ItemsSource.dev,
    this.adminSession = false,
    this.validPassword = 'senha-certa',
    this.previewTokens = const ['preview-1'],
  });

  /// Simula a API recusando o token do admin.
  void expireAdmin() {
    adminSession = false;
    _expired.add(null);
  }

  @override
  Stream<void> get adminSessionExpired => _expired.stream;

  @override
  Future<ItemsSource> getSource() async => source;

  @override
  Future<void> saveSource(ItemsSource source) async => this.source = source;

  @override
  Future<bool> hasAdminSession() async => adminSession;

  @override
  Future<void> loginAdmin({
    required String username,
    required String password,
  }) async {
    loginCalls.add((username, password));
    if (loginError case final error?) throw error;
    if (password != validPassword) {
      throw const AdminLoginFailure('Usuário ou senha inválidos');
    }
    adminSession = true;
  }

  @override
  Future<void> logoutAdmin() async {
    logoutCalls++;
    adminSession = false;
  }

  @override
  Future<String> previewToken({bool renew = false}) async {
    if (!adminSession) {
      _expired.add(null);
      throw const AdminSessionExpiredException();
    }
    if (renew) renewCalls++;
    final index = previewCalls++;
    return previewTokens[index.clamp(0, previewTokens.length - 1)];
  }
}
