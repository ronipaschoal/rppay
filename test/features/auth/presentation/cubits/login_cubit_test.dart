import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/presentation/cubits/login_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/login_state.dart';

import '../../../../helpers/fake_auth.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());

  LoginCubit build() => LoginCubit(repository: repository);

  group('LoginCubit', () {
    blocTest<LoginCubit, LoginState>(
      'sucesso emite carregando e o usuário (e-mail sem espaços)',
      build: build,
      act: (cubit) =>
          cubit.login(email: ' roni@example.com ', password: 'segredo-123'),
      expect: () => const [LoginLoadingState(), LoginSuccessState(testUser)],
      verify: (_) =>
          expect(repository.loginCalls, [('roni@example.com', 'segredo-123')]),
    );

    for (final (type, message) in [
      (AuthFailureType.unauthorized, 'E-mail ou senha inválidos'),
      (
        AuthFailureType.tooManyRequests,
        'Muitas tentativas. Tente novamente mais tarde.',
      ),
      (AuthFailureType.network, 'Sem conexão com o servidor'),
    ]) {
      blocTest<LoginCubit, LoginState>(
        'falha ${type.name} mostra a mensagem',
        setUp: () => repository.loginError = AuthFailure(type, message),
        build: build,
        act: (cubit) => cubit.login(email: 'a@b.com', password: 'x'),
        expect: () => [const LoginLoadingState(), LoginErrorState(message)],
      );
    }

    blocTest<LoginCubit, LoginState>(
      'erro inesperado mostra uma mensagem genérica',
      setUp: () => repository.loginError = Exception('x'),
      build: build,
      act: (cubit) => cubit.login(email: 'a@b.com', password: 'x'),
      expect: () => const [
        LoginLoadingState(),
        LoginErrorState('Não foi possível entrar. Tente de novo.'),
      ],
    );

    blocTest<LoginCubit, LoginState>(
      'ignora um novo envio enquanto carrega',
      build: build,
      seed: () => const LoginLoadingState(),
      act: (cubit) => cubit.login(email: 'a@b.com', password: 'x'),
      expect: () => const <LoginState>[],
      verify: (_) => expect(repository.loginCalls, isEmpty),
    );
  });
}
