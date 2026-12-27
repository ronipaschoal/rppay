import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/account/domain/entities/account_failure.dart';
import 'package:rppay/features/account/presentation/cubits/deposit_cubit.dart';
import 'package:rppay/features/account/presentation/cubits/deposit_state.dart';

import '../../../../helpers/fake_account.dart';

void main() {
  late FakeAccountRepository repository;
  late int keys;

  DepositCubit build() =>
      DepositCubit(repository: repository, newKey: () => 'chave-${++keys}');

  setUp(() {
    repository = FakeAccountRepository(balance: 1000);
    keys = 0;
  });

  blocTest<DepositCubit, DepositState>(
    'deposita com uma Idempotency-Key nova',
    build: build,
    act: (cubit) => cubit.deposit(5000),
    expect: () => [
      const DepositLoadingState(),
      DepositSuccessState(
        testDeposit(amountCents: 5000, balanceAfterCents: 6000),
      ),
    ],
    verify: (_) => expect(repository.depositCalls, [(5000, 'chave-1')]),
  );

  blocTest<DepositCubit, DepositState>(
    'erro da API vira a mensagem dela',
    setUp: () => repository.depositError = const AccountFailure(
      AccountFailureType.invalidInput,
      'O valor máximo por operação é R\$ 10.000,00',
    ),
    build: build,
    act: (cubit) => cubit.deposit(2000000),
    expect: () => const [
      DepositLoadingState(),
      DepositErrorState('O valor máximo por operação é R\$ 10.000,00'),
    ],
  );

  blocTest<DepositCubit, DepositState>(
    '401 marca a sessão como expirada',
    setUp: () => repository.depositError = const AccountFailure(
      AccountFailureType.unauthorized,
      'Sessão expirada. Entre novamente.',
    ),
    build: build,
    act: (cubit) => cubit.deposit(100),
    expect: () => const [
      DepositLoadingState(),
      DepositErrorState(
        'Sessão expirada. Entre novamente.',
        sessionExpired: true,
      ),
    ],
  );

  blocTest<DepositCubit, DepositState>(
    'depois de uma falha de rede, tentar o mesmo valor reaproveita a chave',
    setUp: () => repository.depositError = const AccountFailure(
      AccountFailureType.network,
      'Sem conexão com o servidor',
    ),
    build: build,
    act: (cubit) async {
      await cubit.deposit(100);
      repository.depositError = null;
      await cubit.deposit(100);
      // Depois do sucesso, o próximo depósito é outro: chave nova.
      await cubit.deposit(100);
    },
    verify: (_) => expect(repository.depositCalls, [
      (100, 'chave-1'),
      (100, 'chave-1'),
      (100, 'chave-2'),
    ]),
  );

  blocTest<DepositCubit, DepositState>(
    'outro valor, ou erro definitivo da API, usa chave nova',
    setUp: () => repository.depositError = const AccountFailure(
      AccountFailureType.network,
      'Sem conexão com o servidor',
    ),
    build: build,
    act: (cubit) async {
      await cubit.deposit(100);
      await cubit.deposit(200);
      repository.depositError = const AccountFailure(
        AccountFailureType.invalidInput,
        'Dados inválidos',
      );
      await cubit.deposit(200);
      await cubit.deposit(200);
    },
    verify: (_) => expect(repository.depositCalls.map((c) => c.$2), [
      'chave-1',
      'chave-2',
      'chave-2',
      'chave-3',
    ]),
  );
}
