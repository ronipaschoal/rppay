import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/items_source/domain/entities/items_source.dart';
import 'package:rppay/features/items_source/presentation/cubits/items_source_cubit.dart';
import 'package:rppay/features/items_source/presentation/cubits/items_source_state.dart';

import '../../../../helpers/fake_items_source.dart';

void main() {
  late FakeItemsSourceRepository repository;

  setUp(() => repository = FakeItemsSourceRepository());

  ItemsSourceLoadedState loaded(
    ItemsSource source, {
    bool admin = false,
    bool loginRequired = false,
  }) => ItemsSourceLoadedState(
    source: source,
    hasAdminSession: admin,
    loginRequired: loginRequired,
  );

  group('ItemsSourceCubit', () {
    test('começa em DEV', () {
      final cubit = ItemsSourceCubit(repository: repository);
      expect(cubit.state, const ItemsSourceInitialState());
      expect(cubit.state.source, ItemsSource.dev);
    });

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'load lê a origem salva e a sessão de admin',
      setUp: () => repository
        ..source = ItemsSource.draft
        ..adminSession = true,
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) => cubit.load(),
      expect: () => [loaded(ItemsSource.draft, admin: true)],
    );

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'select prod troca e salva',
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) => cubit.select(ItemsSource.prod),
      expect: () => [loaded(ItemsSource.prod)],
      verify: (_) => expect(repository.source, ItemsSource.prod),
    );

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'select draft sem sessão pede login e não troca',
      setUp: () => repository.source = ItemsSource.prod,
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) async {
        await cubit.load();
        await cubit.select(ItemsSource.draft);
      },
      expect: () => [
        loaded(ItemsSource.prod),
        loaded(ItemsSource.prod, loginRequired: true),
      ],
      verify: (_) => expect(repository.source, ItemsSource.prod),
    );

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'select draft com sessão troca direto',
      setUp: () => repository.adminSession = true,
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) => cubit.select(ItemsSource.draft),
      expect: () => [loaded(ItemsSource.draft, admin: true)],
    );

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'adminSignedIn passa para o rascunho',
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) async {
        await cubit.select(ItemsSource.draft);
        await cubit.adminSignedIn();
      },
      expect: () => [
        loaded(ItemsSource.dev, loginRequired: true),
        loaded(ItemsSource.draft, admin: true),
      ],
      verify: (_) => expect(repository.source, ItemsSource.draft),
    );

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'cancelLogin mantém a origem atual',
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) async {
        await cubit.select(ItemsSource.draft);
        await cubit.cancelLogin();
      },
      expect: () => [
        loaded(ItemsSource.dev, loginRequired: true),
        loaded(ItemsSource.dev),
      ],
    );

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'admin recusado com o rascunho em uso pede login de novo; '
      'desistir volta para dev',
      setUp: () => repository
        ..source = ItemsSource.draft
        ..adminSession = true,
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) async {
        await cubit.load();
        repository.expireAdmin();
        await Future<void>.delayed(Duration.zero);
        await cubit.cancelLogin();
      },
      expect: () => [
        loaded(ItemsSource.draft, admin: true),
        loaded(ItemsSource.draft, loginRequired: true),
        loaded(ItemsSource.dev),
      ],
      verify: (_) => expect(repository.source, ItemsSource.dev),
    );

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'admin recusado fora do rascunho só atualiza a sessão',
      setUp: () => repository
        ..source = ItemsSource.prod
        ..adminSession = true,
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) async {
        await cubit.load();
        repository.expireAdmin();
      },
      expect: () => [
        loaded(ItemsSource.prod, admin: true),
        loaded(ItemsSource.prod),
      ],
    );

    blocTest<ItemsSourceCubit, ItemsSourceState>(
      'logoutAdmin no rascunho sai e passa para a produção publicada',
      setUp: () => repository
        ..source = ItemsSource.draft
        ..adminSession = true,
      build: () => ItemsSourceCubit(repository: repository),
      act: (cubit) async {
        await cubit.load();
        await cubit.logoutAdmin();
      },
      expect: () => [
        loaded(ItemsSource.draft, admin: true),
        loaded(ItemsSource.prod),
      ],
      verify: (_) {
        expect(repository.logoutCalls, 1);
        expect(repository.source, ItemsSource.prod);
      },
    );

    for (final source in [ItemsSource.dev, ItemsSource.prod]) {
      blocTest<ItemsSourceCubit, ItemsSourceState>(
        'logoutAdmin fora do rascunho (${source.name}) mantém a origem',
        setUp: () => repository
          ..source = source
          ..adminSession = true,
        build: () => ItemsSourceCubit(repository: repository),
        act: (cubit) async {
          await cubit.load();
          await cubit.logoutAdmin();
        },
        expect: () => [loaded(source, admin: true), loaded(source)],
        verify: (_) {
          expect(repository.logoutCalls, 1);
          expect(repository.source, source);
        },
      );
    }
  });
}
