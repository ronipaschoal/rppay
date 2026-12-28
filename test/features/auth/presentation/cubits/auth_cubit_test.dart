import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/domain/entities/auth_user_entity.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_state.dart';

import '../../../../helpers/fake_auth.dart';

const _renamed = AuthUserEntity(
  id: 1234567,
  name: 'Roni P.',
  email: 'roni@example.com',
);

final _now = DateTime.utc(2026, 12, 26);

void main() {
  late FakeAuthRepository repository;

  AuthCubit build() => AuthCubit(repository: repository, now: () => _now);

  group('AuthCubit.checkSession', () {
    blocTest<AuthCubit, AuthState>(
      'sem sessão salva vai ao login, sem aviso',
      setUp: () => repository = FakeAuthRepository(),
      build: build,
      act: (cubit) => cubit.checkSession(),
      expect: () => const [AuthCheckingState(), AuthUnauthenticatedState()],
    );

    blocTest<AuthCubit, AuthState>(
      'com sessão válida entra com o usuário salvo e confere na API',
      setUp: () => repository = FakeAuthRepository(
        stored: testSession(expiresAt: _now.add(const Duration(days: 1))),
      )..meUser = _renamed,
      build: build,
      act: (cubit) => cubit.checkSession(),
      expect: () => const [
        AuthCheckingState(),
        AuthAuthenticatedState(testUser),
        AuthAuthenticatedState(_renamed),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      'sessão vencida é apagada e vai ao login avisando',
      setUp: () =>
          repository = FakeAuthRepository(stored: testSession(expiresAt: _now)),
      build: build,
      act: (cubit) => cubit.checkSession(),
      expect: () => const [
        AuthCheckingState(),
        AuthUnauthenticatedState(message: 'Sessão expirada. Entre novamente.'),
      ],
      verify: (_) {
        expect(repository.clearCalls, 1);
        expect(repository.stored, isNull);
      },
    );

    blocTest<AuthCubit, AuthState>(
      '/auth/me com 401 volta ao login avisando',
      setUp: () => repository = FakeAuthRepository(
        stored: testSession(expiresAt: _now.add(const Duration(days: 1))),
      )..meError = const AuthFailure(AuthFailureType.unauthorized, 'x'),
      build: build,
      act: (cubit) => cubit.checkSession(),
      expect: () => const [
        AuthCheckingState(),
        AuthAuthenticatedState(testUser),
        AuthUnauthenticatedState(message: 'Sessão expirada. Entre novamente.'),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      '/auth/me sem internet continua dentro com o usuário salvo',
      setUp: () => repository = FakeAuthRepository(
        stored: testSession(expiresAt: _now.add(const Duration(days: 1))),
      )..meError = const AuthFailure(AuthFailureType.network, 'x'),
      build: build,
      act: (cubit) => cubit.checkSession(),
      expect: () => const [
        AuthCheckingState(),
        AuthAuthenticatedState(testUser),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      '/auth/me com erro inesperado continua dentro',
      setUp: () => repository = FakeAuthRepository(
        stored: testSession(expiresAt: _now.add(const Duration(days: 1))),
      )..meError = Exception('falha'),
      build: build,
      act: (cubit) => cubit.checkSession(),
      expect: () => const [
        AuthCheckingState(),
        AuthAuthenticatedState(testUser),
      ],
    );
  });

  group('AuthCubit', () {
    blocTest<AuthCubit, AuthState>(
      'signedIn entra com o usuário',
      setUp: () => repository = FakeAuthRepository(),
      build: build,
      act: (cubit) => cubit.signedIn(testUser),
      expect: () => const [AuthAuthenticatedState(testUser)],
    );

    blocTest<AuthCubit, AuthState>(
      'logout encerra a sessão e vai ao login avisando',
      setUp: () => repository = FakeAuthRepository(stored: testSession()),
      build: build,
      seed: () => const AuthAuthenticatedState(testUser),
      act: (cubit) => cubit.logout(),
      expect: () => const [
        AuthUnauthenticatedState(message: 'Você saiu da conta'),
      ],
      verify: (_) {
        expect(repository.logoutCalls, 1);
        expect(repository.stored, isNull);
      },
    );
  });

  group('AuthCubit.sessionExpired', () {
    blocTest<AuthCubit, AuthState>(
      'logado: apaga a sessão e volta ao login com o aviso',
      setUp: () => repository = FakeAuthRepository(stored: testSession()),
      build: build,
      seed: () => const AuthAuthenticatedState(testUser),
      act: (cubit) => cubit.sessionExpired(),
      expect: () => const [
        AuthUnauthenticatedState(message: AuthCubit.sessionExpiredMessage),
      ],
      verify: (_) {
        expect(repository.clearCalls, 1);
        expect(repository.stored, isNull);
      },
    );

    blocTest<AuthCubit, AuthState>(
      'fora da conta não faz nada',
      setUp: () => repository = FakeAuthRepository(),
      build: build,
      seed: () => const AuthUnauthenticatedState(),
      act: (cubit) => cubit.sessionExpired(),
      expect: () => const <AuthState>[],
      verify: (_) => expect(repository.clearCalls, 0),
    );
  });

  group('AuthCubit.accountDeleted', () {
    blocTest<AuthCubit, AuthState>(
      'volta ao login com o aviso de conta excluída',
      setUp: () => repository = FakeAuthRepository(),
      build: build,
      seed: () => const AuthAuthenticatedState(testUser),
      act: (cubit) => cubit.accountDeleted(),
      expect: () => const [
        AuthUnauthenticatedState(message: AuthCubit.accountDeletedMessage),
      ],
    );
  });
}
