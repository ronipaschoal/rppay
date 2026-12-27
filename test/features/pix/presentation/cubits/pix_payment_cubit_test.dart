import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/account/domain/entities/account_failure.dart';
import 'package:rppay/features/account/domain/entities/pix_key_type.dart';
import 'package:rppay/features/pix/domain/entities/pix_payment_draft_entity.dart';
import 'package:rppay/features/pix/presentation/cubits/pix_payment_cubit.dart';
import 'package:rppay/features/pix/presentation/cubits/pix_payment_state.dart';

import '../../../../helpers/fake_account.dart';

const _draft = PixPaymentDraftEntity(
  amountCents: 12345,
  key: '52998224725',
  keyType: PixKeyType.cpf,
  description: 'Almoço',
);

void main() {
  late FakeAccountRepository repository;
  late int keys;

  PixPaymentCubit build() =>
      PixPaymentCubit(repository: repository, newKey: () => 'chave-${++keys}');

  setUp(() {
    repository = FakeAccountRepository(balance: 100000);
    keys = 0;
  });

  blocTest<PixPaymentCubit, PixPaymentState>(
    'envia o Pix com a senha e a Idempotency-Key',
    build: build,
    act: (cubit) => cubit.submit(_draft, 'segredo-123'),
    expect: () => [
      const PixPaymentLoadingState(),
      PixPaymentSuccessState(testPix()),
    ],
    verify: (_) => expect(repository.pixCalls.single, {
      'amountCents': 12345,
      'key': '52998224725',
      'keyType': PixKeyType.cpf,
      'description': 'Almoço',
      'password': 'segredo-123',
      'idempotencyKey': 'chave-1',
    }),
  );

  blocTest<PixPaymentCubit, PixPaymentState>(
    'senha errada vira erro do tipo wrongPassword',
    setUp: () => repository.pixError = const AccountFailure(
      AccountFailureType.wrongPassword,
      'Senha incorreta',
    ),
    build: build,
    act: (cubit) => cubit.submit(_draft, 'errada'),
    expect: () => const [
      PixPaymentLoadingState(),
      PixPaymentErrorState(
        'Senha incorreta',
        type: AccountFailureType.wrongPassword,
      ),
    ],
    verify: (cubit) {
      final state = cubit.state as PixPaymentErrorState;
      expect(state.wrongPassword, isTrue);
      expect(state.sessionExpired, isFalse);
    },
  );

  blocTest<PixPaymentCubit, PixPaymentState>(
    'Saldo insuficiente vem com a mensagem da API',
    setUp: () => repository.pixError = const AccountFailure(
      AccountFailureType.invalidInput,
      'Saldo insuficiente',
    ),
    build: build,
    act: (cubit) => cubit.submit(_draft, 'x'),
    expect: () => const [
      PixPaymentLoadingState(),
      PixPaymentErrorState(
        'Saldo insuficiente',
        type: AccountFailureType.invalidInput,
      ),
    ],
  );

  blocTest<PixPaymentCubit, PixPaymentState>(
    'repetir depois de falha de rede reaproveita a chave; senha errada não',
    setUp: () => repository.pixError = const AccountFailure(
      AccountFailureType.network,
      'Sem conexão com o servidor',
    ),
    build: build,
    act: (cubit) async {
      await cubit.submit(_draft, 'x');
      await cubit.submit(_draft, 'x');
      repository.pixError = const AccountFailure(
        AccountFailureType.wrongPassword,
        'Senha incorreta',
      );
      await cubit.submit(_draft, 'x');
      repository.pixError = null;
      await cubit.submit(_draft, 'y');
    },
    verify: (_) => expect(repository.pixCalls.map((c) => c['idempotencyKey']), [
      'chave-1',
      'chave-1',
      'chave-1',
      'chave-2',
    ]),
  );

  blocTest<PixPaymentCubit, PixPaymentState>(
    'clearError volta ao estado inicial',
    build: build,
    seed: () => const PixPaymentErrorState('x'),
    act: (cubit) => cubit.clearError(),
    expect: () => const [PixPaymentInitialState()],
  );
}
