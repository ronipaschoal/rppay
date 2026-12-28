import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/presentation/cubits/delete_account_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/delete_account_state.dart';

import '../../../../helpers/fake_auth.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository(stored: testSession()));

  DeleteAccountCubit build() => DeleteAccountCubit(repository: repository);

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    'senha certa exclui a conta',
    build: build,
    act: (cubit) => cubit.deleteAccount('senha-do-app-1'),
    expect: () => const [
      DeleteAccountLoadingState(),
      DeleteAccountSuccessState(),
    ],
    verify: (_) {
      expect(repository.deleteCalls, ['senha-do-app-1']);
      expect(repository.stored, isNull);
    },
  );

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    'senha errada vira erro no campo da senha',
    setUp: () => repository.deleteError = const AuthFailure(
      AuthFailureType.wrongPassword,
      'Senha incorreta',
    ),
    build: build,
    act: (cubit) => cubit.deleteAccount('errada'),
    expect: () => const [
      DeleteAccountLoadingState(),
      DeleteAccountErrorState('Senha incorreta', wrongPassword: true),
    ],
    verify: (_) => expect(repository.stored, isNotNull),
  );

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    '422 usa a mensagem do campo password',
    setUp: () => repository.deleteError = const AuthFailure(
      AuthFailureType.invalidInput,
      'Dados inválidos',
      fields: {'password': 'Informe a senha'},
    ),
    build: build,
    act: (cubit) => cubit.deleteAccount(''),
    expect: () => const [
      DeleteAccountLoadingState(),
      DeleteAccountErrorState('Informe a senha', wrongPassword: true),
    ],
  );

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    'bloqueio (429) e sem internet mostram a mensagem geral',
    setUp: () => repository.deleteError = const AuthFailure(
      AuthFailureType.tooManyRequests,
      'Muitas tentativas de senha. Tente novamente em 15 minutos.',
    ),
    build: build,
    act: (cubit) => cubit.deleteAccount('x'),
    expect: () => const [
      DeleteAccountLoadingState(),
      DeleteAccountErrorState(
        'Muitas tentativas de senha. Tente novamente em 15 minutos.',
      ),
    ],
  );

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    '401 marca a sessão como expirada',
    setUp: () => repository.deleteError = const AuthFailure(
      AuthFailureType.unauthorized,
      'Sessão expirada. Entre novamente.',
    ),
    build: build,
    act: (cubit) => cubit.deleteAccount('x'),
    expect: () => const [
      DeleteAccountLoadingState(),
      DeleteAccountErrorState(
        'Sessão expirada. Entre novamente.',
        sessionExpired: true,
      ),
    ],
  );

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    'erro inesperado vira a mensagem genérica',
    setUp: () => repository.deleteError = StateError('x'),
    build: build,
    act: (cubit) => cubit.deleteAccount('x'),
    expect: () => const [
      DeleteAccountLoadingState(),
      DeleteAccountErrorState(DeleteAccountCubit.genericError),
    ],
  );

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    'ignora um segundo pedido enquanto o primeiro não termina',
    setUp: () => repository.pending = Completer<void>(),
    build: build,
    act: (cubit) async {
      unawaited(cubit.deleteAccount('a'));
      unawaited(cubit.deleteAccount('b'));
      await Future<void>.delayed(Duration.zero);
      repository.pending!.complete();
    },
    wait: const Duration(milliseconds: 10),
    expect: () => const [
      DeleteAccountLoadingState(),
      DeleteAccountSuccessState(),
    ],
    verify: (_) => expect(repository.deleteCalls, ['a']),
  );

  blocTest<DeleteAccountCubit, DeleteAccountState>(
    'clearError volta ao estado inicial',
    build: build,
    seed: () => const DeleteAccountErrorState('x', wrongPassword: true),
    act: (cubit) => cubit.clearError(),
    expect: () => const [DeleteAccountInitialState()],
  );
}
