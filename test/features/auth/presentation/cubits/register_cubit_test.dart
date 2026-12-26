import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/presentation/cubits/register_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/register_state.dart';

import '../../../../helpers/fake_auth.dart';

const _emailTaken = 'Já existe uma conta com este e-mail';

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());

  RegisterCubit build() => RegisterCubit(repository: repository);

  Future<void> register(RegisterCubit cubit) => cubit.register(
    name: ' Roni Paschoal ',
    email: 'roni@example.com ',
    password: 'segredo-123',
  );

  group('RegisterCubit', () {
    blocTest<RegisterCubit, RegisterState>(
      'sucesso emite carregando e o usuário (nome e e-mail sem espaços)',
      build: build,
      act: register,
      expect: () => const [
        RegisterLoadingState(),
        RegisterSuccessState(testUser),
      ],
      verify: (_) => expect(repository.registerCalls, [
        ('Roni Paschoal', 'roni@example.com', 'segredo-123'),
      ]),
    );

    blocTest<RegisterCubit, RegisterState>(
      '409 põe o erro no campo e-mail, sem mensagem geral',
      setUp: () => repository.registerError = const AuthFailure(
        AuthFailureType.emailTaken,
        _emailTaken,
        fields: {'email': _emailTaken},
      ),
      build: build,
      act: register,
      expect: () => const [
        RegisterLoadingState(),
        RegisterErrorState(null, fieldErrors: {'email': _emailTaken}),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      '422 põe cada erro no seu campo',
      setUp: () => repository.registerError = const AuthFailure(
        AuthFailureType.invalidInput,
        'Dados inválidos',
        fields: {
          'name': 'Informe um nome de 2 a 100 caracteres',
          'password': 'A senha deve ter ao menos 10 caracteres',
        },
      ),
      build: build,
      act: register,
      expect: () => const [
        RegisterLoadingState(),
        RegisterErrorState(
          null,
          fieldErrors: {
            'name': 'Informe um nome de 2 a 100 caracteres',
            'password': 'A senha deve ter ao menos 10 caracteres',
          },
        ),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      '429 mostra a mensagem geral',
      setUp: () => repository.registerError = const AuthFailure(
        AuthFailureType.tooManyRequests,
        'Muitas tentativas. Tente novamente mais tarde.',
      ),
      build: build,
      act: register,
      expect: () => const [
        RegisterLoadingState(),
        RegisterErrorState('Muitas tentativas. Tente novamente mais tarde.'),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      'sem internet mostra a mensagem geral',
      setUp: () => repository.registerError = const AuthFailure(
        AuthFailureType.network,
        'Sem conexão com o servidor',
      ),
      build: build,
      act: register,
      expect: () => const [
        RegisterLoadingState(),
        RegisterErrorState('Sem conexão com o servidor'),
      ],
    );

    blocTest<RegisterCubit, RegisterState>(
      'clearFieldError tira só o erro do campo editado',
      build: build,
      seed: () => const RegisterErrorState(
        null,
        fieldErrors: {'name': 'a', 'email': 'b'},
      ),
      act: (cubit) => cubit
        ..clearFieldError('email')
        ..clearFieldError('email'),
      expect: () => const [
        RegisterErrorState(null, fieldErrors: {'name': 'a'}),
      ],
    );
  });
}
