import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/preview/preview_mode.dart';
import 'package:rppay/features/drawer/domain/entities/drawer_item_entity.dart';
import 'package:rppay/features/drawer/domain/repositories/drawer_repository.dart';
import 'package:rppay/features/drawer/presentation/cubits/drawer_cubit.dart';
import 'package:rppay/features/drawer/presentation/cubits/drawer_state.dart';

/// Cada `getItems` espera o próximo [Completer] de [responses].
class _SlowDrawerRepository implements DrawerRepository {
  final responses = <Completer<List<DrawerItemEntity>>>[];

  @override
  Future<List<DrawerItemEntity>> getItems() {
    final completer = Completer<List<DrawerItemEntity>>();
    responses.add(completer);
    return completer.future;
  }

  @override
  Future<List<DrawerItemEntity>?> getCachedItems() async => null;
}

class _FakeDrawerRepository implements DrawerRepository {
  _FakeDrawerRepository({this.items = const [], this.error, this.cached});

  final List<DrawerItemEntity> items;
  final Object? error;
  final List<DrawerItemEntity>? cached;

  @override
  Future<List<DrawerItemEntity>> getItems() async {
    if (error != null) throw error!;
    return items;
  }

  @override
  Future<List<DrawerItemEntity>?> getCachedItems() async => cached;
}

void main() {
  const items = [
    DrawerItemEntity(
      kind: DrawerItemKind.item,
      label: 'Início',
      icon: 'home',
      action: DrawerItemAction.tab,
      actionValue: 'home',
    ),
    DrawerItemEntity(kind: DrawerItemKind.divider),
  ];

  group('DrawerCubit', () {
    test('estado inicial é DrawerInitialState', () {
      expect(
        DrawerCubit(repository: _FakeDrawerRepository()).state,
        const DrawerInitialState(),
      );
    });

    blocTest<DrawerCubit, DrawerState>(
      'loadItems emite loading e success com os itens',
      build: () => DrawerCubit(repository: _FakeDrawerRepository(items: items)),
      act: (cubit) => cubit.loadItems(),
      expect: () => [
        const DrawerLoadingState(),
        const DrawerSuccessState(items),
      ],
    );

    blocTest<DrawerCubit, DrawerState>(
      'loadItems emite error quando o repositório falha',
      build: () => DrawerCubit(
        repository: _FakeDrawerRepository(error: Exception('offline')),
      ),
      act: (cubit) => cubit.loadItems(),
      expect: () => [
        const DrawerLoadingState(),
        const DrawerErrorState('Erro ao carregar o menu: Exception: offline'),
      ],
    );

    blocTest<DrawerCubit, DrawerState>(
      'loadItems mostra os itens salvos quando a API falha',
      build: () => DrawerCubit(
        repository: _FakeDrawerRepository(
          cached: items,
          error: Exception('offline'),
        ),
      ),
      act: (cubit) => cubit.loadItems(),
      expect: () => [
        const DrawerLoadingState(),
        const DrawerSuccessState(items),
      ],
    );

    blocTest<DrawerCubit, DrawerState>(
      'loadItems mostra o cache e depois os itens novos da API',
      build: () => DrawerCubit(
        repository: _FakeDrawerRepository(cached: [items.last], items: items),
      ),
      act: (cubit) => cubit.loadItems(),
      expect: () => [
        const DrawerLoadingState(),
        DrawerSuccessState([items.last]),
        const DrawerSuccessState(items),
      ],
    );

    blocTest<DrawerCubit, DrawerState>(
      'refresh atualiza os itens sem passar pelo loading',
      build: () => DrawerCubit(repository: _FakeDrawerRepository(items: items)),
      seed: () => DrawerSuccessState([items.last]),
      act: (cubit) => cubit.refresh(),
      expect: () => [const DrawerSuccessState(items)],
    );

    blocTest<DrawerCubit, DrawerState>(
      'refresh mantém os itens na tela quando a API falha',
      build: () => DrawerCubit(
        repository: _FakeDrawerRepository(error: Exception('offline')),
      ),
      seed: () => const DrawerSuccessState(items),
      act: (cubit) => cubit.refresh(),
      expect: () => <DrawerState>[],
    );

    blocTest<DrawerCubit, DrawerState>(
      'pré-visualização expirada mostra a mensagem do simulador',
      build: () => DrawerCubit(
        repository: _FakeDrawerRepository(
          error: const PreviewExpiredException(),
        ),
      ),
      act: (cubit) => cubit.loadItems(),
      expect: () => [
        const DrawerLoadingState(),
        const DrawerErrorState(
          'Pré-visualização expirada — recarregue o simulador',
        ),
      ],
    );

    test('loadItems de novo descarta a resposta da carga anterior', () async {
      final repository = _SlowDrawerRepository();
      final cubit = DrawerCubit(repository: repository);
      const other = [DrawerItemEntity(kind: DrawerItemKind.divider)];

      final first = cubit.loadItems();
      await Future<void>.delayed(Duration.zero);
      final second = cubit.loadItems();
      await Future<void>.delayed(Duration.zero);
      expect(repository.responses, hasLength(2));

      repository.responses[1].complete(other);
      await second;
      repository.responses[0].complete(items);
      await first;

      expect(cubit.state, const DrawerSuccessState(other));
      await cubit.close();
    });
  });
}
