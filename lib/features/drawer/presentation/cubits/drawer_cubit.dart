import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/drawer_repository.dart';
import 'drawer_state.dart';

class DrawerCubit extends Cubit<DrawerState> {
  final DrawerRepository repository;

  DrawerCubit({required this.repository}) : super(const DrawerInitialState());

  Future<void> loadItems() async {
    emit(const DrawerLoadingState());
    try {
      final items = await repository.getItems();
      emit(DrawerSuccessState(items));
    } catch (e) {
      emit(DrawerErrorState('Erro ao carregar o menu: ${e.toString()}'));
    }
  }
}
