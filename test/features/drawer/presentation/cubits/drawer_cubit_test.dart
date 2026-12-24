import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/drawer/domain/entities/drawer_item_entity.dart';
import 'package:rppay/features/drawer/domain/repositories/drawer_repository.dart';
import 'package:rppay/features/drawer/presentation/cubits/drawer_cubit.dart';
import 'package:rppay/features/drawer/presentation/cubits/drawer_state.dart';

class _FakeDrawerRepository implements DrawerRepository {
  _FakeDrawerRepository({this.items = const [], this.error});

  final List<DrawerItemEntity> items;
  final Object? error;

  @override
  Future<List<DrawerItemEntity>> getItems() async {
    if (error != null) throw error!;
    return items;
  }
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
  });
}
