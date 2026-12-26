import '../entities/drawer_item_entity.dart';

abstract class DrawerRepository {
  /// Lê os itens da API e guarda a resposta no aparelho.
  Future<List<DrawerItemEntity>> getItems();

  /// Itens da última leitura bem-sucedida, salvos no aparelho; `null` se
  /// ainda não houver.
  Future<List<DrawerItemEntity>?> getCachedItems();
}
