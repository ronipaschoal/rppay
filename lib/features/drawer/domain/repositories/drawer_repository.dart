import '../entities/drawer_item_entity.dart';

abstract class DrawerRepository {
  Future<List<DrawerItemEntity>> getItems();
}
