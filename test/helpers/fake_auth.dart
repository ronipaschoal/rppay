import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/domain/entities/auth_session_entity.dart';
import 'package:rppay/features/auth/domain/entities/auth_user_entity.dart';
import 'package:rppay/features/auth/domain/repositories/auth_repository.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';

const testUser = AuthUserEntity(
  id: 1234567,
  name: 'Roni Paschoal',
  email: 'roni@example.com',
);

AuthSessionEntity testSession({
  AuthUserEntity user = testUser,
  DateTime? expiresAt,
}) => AuthSessionEntity(
  token: 'a' * 64,
  expiresAt: expiresAt ?? DateTime.now().add(const Duration(days: 30)),
  user: user,
);

/// Repositório de contas em memória. Cada resposta pode ser trocada por uma
/// falha ([loginError], [registerError], [meError]) ou segurada por um
/// [Completer] ([pending]) para ver o carregamento.
class FakeAuthRepository implements AuthRepository {
  AuthSessionEntity? stored;
  AuthUserEntity user;
  Object? loginError;
  Object? registerError;
  Object? meError;
  Object? deleteError;
  final deleteCalls = <String>[];
  AuthUserEntity? meUser;
  Completer<void>? pending;

  int logoutCalls = 0;
  int clearCalls = 0;
  final loginCalls = <(String, String)>[];
  final registerCalls = <(String, String, String)>[];

  FakeAuthRepository({this.stored, this.user = testUser});

  @override
  Future<AuthSessionEntity?> getStoredSession() async => stored;

  @override
  Future<AuthSessionEntity> login({
    required String email,
    required String password,
  }) async {
    loginCalls.add((email, password));
    await pending?.future;
    if (loginError case final error?) throw error;
    return stored = testSession(user: user);
  }

  @override
  Future<AuthSessionEntity> register({
    required String name,
    required String email,
    required String password,
  }) async {
    registerCalls.add((name, email, password));
    await pending?.future;
    if (registerError case final error?) throw error;
    return stored = testSession(user: user);
  }

  @override
  Future<AuthUserEntity> fetchCurrentUser() async {
    await pending?.future;
    if (meError case final AuthFailure error) {
      if (error.type == AuthFailureType.unauthorized) stored = null;
      throw error;
    }
    if (meError case final error?) throw error;
    return meUser ?? stored!.user;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
    stored = null;
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    deleteCalls.add(password);
    await pending?.future;
    if (deleteError case final AuthFailure error) {
      if (error.type == AuthFailureType.unauthorized) stored = null;
      throw error;
    }
    if (deleteError case final error?) throw error;
    stored = null;
  }

  @override
  Future<void> clearSession() async {
    clearCalls++;
    stored = null;
  }
}

/// [home] num `MaterialApp` com o repositório e o `AuthCubit` que o `App`
/// fornece, já com [testUser] logado (a não ser que [cubit] seja passado).
Widget withAuth(
  Widget home, {
  FakeAuthRepository? repository,
  AuthCubit? cubit,
}) {
  final repo = repository ?? FakeAuthRepository(stored: testSession());
  return RepositoryProvider<AuthRepository>.value(
    value: repo,
    child: BlocProvider(
      create: (_) => cubit ?? (AuthCubit(repository: repo)..signedIn(testUser)),
      child: MaterialApp(home: home),
    ),
  );
}
