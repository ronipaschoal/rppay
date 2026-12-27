import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/account/domain/entities/account_failure.dart';
import 'package:rppay/features/account/domain/entities/transaction_page_entity.dart';
import 'package:rppay/features/account/presentation/cubits/account_cubit.dart';
import 'package:rppay/features/account/presentation/cubits/account_state.dart';

import '../../../../helpers/fake_account.dart';

const _network = AccountFailure(
  AccountFailureType.network,
  'Sem conexão com o servidor',
);
const _expired = AccountFailure(
  AccountFailureType.unauthorized,
  'Sessão expirada. Entre novamente.',
);

void main() {
  late FakeAccountRepository repository;
  final pix = testPix(id: 2);
  final deposit = testDeposit(id: 1);
  final first = TransactionPageEntity(items: [pix], nextBefore: 2);
  final second = TransactionPageEntity(items: [deposit]);

  AccountCubit build() => AccountCubit(repository: repository);
  AccountSuccessState loaded() => AccountSuccessState(
    balanceCents: 87655,
    transactions: [pix],
    nextBefore: 2,
  );

  setUp(() {
    repository = FakeAccountRepository(balance: 87655, pages: [first, second]);
  });

  group('AccountCubit.load', () {
    blocTest<AccountCubit, AccountState>(
      'carrega saldo e a primeira página do extrato',
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => [const AccountLoadingState(), loaded()],
      verify: (_) =>
          expect(repository.transactionCalls, [(AccountCubit.pageSize, null)]),
    );

    blocTest<AccountCubit, AccountState>(
      'falha no saldo vira erro com a mensagem',
      setUp: () => repository.balanceError = _network,
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        AccountLoadingState(),
        AccountErrorState('Sem conexão com o servidor'),
      ],
    );

    blocTest<AccountCubit, AccountState>(
      'falha no extrato também',
      setUp: () => repository.transactionsError = _network,
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        AccountLoadingState(),
        AccountErrorState('Sem conexão com o servidor'),
      ],
    );

    blocTest<AccountCubit, AccountState>(
      '401 marca a sessão como expirada',
      setUp: () => repository.balanceError = _expired,
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        AccountLoadingState(),
        AccountErrorState(
          'Sessão expirada. Entre novamente.',
          sessionExpired: true,
        ),
      ],
    );

    blocTest<AccountCubit, AccountState>(
      'erro inesperado vira uma mensagem genérica',
      setUp: () => repository.balanceError = StateError('x'),
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => const [
        AccountLoadingState(),
        AccountErrorState('Não foi possível carregar sua conta'),
      ],
    );
  });

  group('AccountCubit.refresh', () {
    blocTest<AccountCubit, AccountState>(
      'com dados na tela, atualiza sem carregamento',
      build: build,
      seed: () => AccountSuccessState(balanceCents: 0, transactions: const []),
      act: (cubit) => cubit.refresh(),
      expect: () => [loaded()],
    );

    blocTest<AccountCubit, AccountState>(
      'se falhar, mantém o que está na tela',
      setUp: () => repository.balanceError = _network,
      build: build,
      seed: loaded,
      act: (cubit) => cubit.refresh(),
      expect: () => const <AccountState>[],
    );

    blocTest<AccountCubit, AccountState>(
      'mas 401 vira erro de sessão expirada',
      setUp: () => repository.balanceError = _expired,
      build: build,
      seed: loaded,
      act: (cubit) => cubit.refresh(),
      expect: () => const [
        AccountErrorState(
          'Sessão expirada. Entre novamente.',
          sessionExpired: true,
        ),
      ],
    );

    blocTest<AccountCubit, AccountState>(
      'sem dados na tela, carrega com o carregamento',
      build: build,
      seed: () => const AccountErrorState('x'),
      act: (cubit) => cubit.refresh(),
      expect: () => [const AccountLoadingState(), loaded()],
    );

    blocTest<AccountCubit, AccountState>(
      'chamadas ao mesmo tempo fazem uma busca só',
      build: build,
      seed: loaded,
      act: (cubit) => Future.wait([cubit.refresh(), cubit.refresh()]),
      verify: (_) => expect(repository.transactionCalls, hasLength(1)),
    );
  });

  group('AccountCubit.loadMore', () {
    blocTest<AccountCubit, AccountState>(
      'busca a próxima página e junta ao extrato',
      build: build,
      act: (cubit) async {
        await cubit.load();
        await cubit.loadMore();
      },
      skip: 2,
      expect: () => [
        loaded().copyWith(isLoadingMore: true),
        AccountSuccessState(balanceCents: 87655, transactions: [pix, deposit]),
      ],
      verify: (_) =>
          expect(repository.transactionCalls.last, (AccountCubit.pageSize, 2)),
    );

    blocTest<AccountCubit, AccountState>(
      'sem próxima página não faz nada',
      build: build,
      seed: () => AccountSuccessState(balanceCents: 1, transactions: [pix]),
      act: (cubit) => cubit.loadMore(),
      expect: () => const <AccountState>[],
    );

    blocTest<AccountCubit, AccountState>(
      'se falhar, para o carregamento e mantém a lista',
      build: build,
      seed: loaded,
      act: (cubit) {
        repository.transactionsError = _network;
        return cubit.loadMore();
      },
      expect: () => [loaded().copyWith(isLoadingMore: true), loaded()],
    );
  });
}
