import 'package:equatable/equatable.dart';
import '../../domain/entities/drawer_item_entity.dart';

abstract class DrawerState extends Equatable {
  const DrawerState();

  @override
  List<Object?> get props => [];
}

class DrawerInitialState extends DrawerState {
  const DrawerInitialState();
}

class DrawerLoadingState extends DrawerState {
  const DrawerLoadingState();
}

class DrawerSuccessState extends DrawerState {
  final List<DrawerItemEntity> items;

  const DrawerSuccessState(this.items);

  @override
  List<Object?> get props => [items];
}

class DrawerErrorState extends DrawerState {
  final String message;

  const DrawerErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
