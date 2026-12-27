import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/items_source/domain/entities/items_source_failures.dart';
import 'package:rppay/features/items_source/presentation/cubits/admin_login_cubit.dart';
import 'package:rppay/features/items_source/presentation/cubits/admin_login_state.dart';

import '../../../../helpers/fake_items_source.dart';

void main() {
  late FakeItemsSourceRepository repository;

  setUp(() => repository = FakeItemsSourceRepository());

  group('AdminLoginCubit', () {
    blocTest<AdminLoginCubit, AdminLoginState>(
      'login certo: loading e success (usuário sem espaços)',
      build: () => AdminLoginCubit(repository: repository),
      act: (cubit) => cubit.login(username: ' roni ', password: 'senha-certa'),
      expect: () => [
        const AdminLoginLoadingState(),
        const AdminLoginSuccessState(),
      ],
      verify: (_) {
        expect(repository.loginCalls, [('roni', 'senha-certa')]);
        expect(repository.adminSession, isTrue);
      },
    );

    blocTest<AdminLoginCubit, AdminLoginState>(
      'campos vazios não chamam a API',
      build: () => AdminLoginCubit(repository: repository),
      act: (cubit) => cubit.login(username: '  ', password: ''),
      expect: () => [const AdminLoginErrorState('Informe usuário e senha')],
      verify: (_) => expect(repository.loginCalls, isEmpty),
    );

    blocTest<AdminLoginCubit, AdminLoginState>(
      'senha errada mostra a mensagem da falha',
      build: () => AdminLoginCubit(repository: repository),
      act: (cubit) => cubit.login(username: 'roni', password: 'errada'),
      expect: () => [
        const AdminLoginLoadingState(),
        const AdminLoginErrorState('Usuário ou senha inválidos'),
      ],
    );

    blocTest<AdminLoginCubit, AdminLoginState>(
      'muitas tentativas (429)',
      setUp: () => repository.loginError = const AdminLoginFailure(
        'Muitas tentativas. Tente novamente mais tarde.',
      ),
      build: () => AdminLoginCubit(repository: repository),
      act: (cubit) => cubit.login(username: 'roni', password: 'x'),
      expect: () => [
        const AdminLoginLoadingState(),
        const AdminLoginErrorState(
          'Muitas tentativas. Tente novamente mais tarde.',
        ),
      ],
    );

    blocTest<AdminLoginCubit, AdminLoginState>(
      'erro inesperado vira mensagem genérica',
      setUp: () => repository.loginError = Exception('x'),
      build: () => AdminLoginCubit(repository: repository),
      act: (cubit) => cubit.login(username: 'roni', password: 'x'),
      expect: () => [
        const AdminLoginLoadingState(),
        const AdminLoginErrorState('Erro ao entrar no admin de produção'),
      ],
    );
  });
}
