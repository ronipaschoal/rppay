import '../entities/navigation_menu_entity.dart';

abstract class NavigationRepository {
  /// Lê os menus da API e guarda a resposta no aparelho.
  Future<List<NavigationMenuEntity>> getMenus();

  /// Menus da última leitura bem-sucedida, salvos no aparelho; `null` se
  /// ainda não houver.
  Future<List<NavigationMenuEntity>?> getCachedMenus();
}
