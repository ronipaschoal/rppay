import '../../../../core/network/api_client.dart';
import '../../domain/entities/navigation_menu_entity.dart';
import '../../domain/repositories/navigation_repository.dart';
import '../models/navigation_menu_model.dart';

class NavigationRepositoryImpl implements NavigationRepository {
  final ApiClient _api;

  NavigationRepositoryImpl({ApiClient? api}) : _api = api ?? ApiClient();

  /// GET /menus da `rppay_api`. Menus inválidos ou de tipos desconhecidos
  /// são descartados pelo [NavigationMenuModel.fromJson].
  @override
  Future<List<NavigationMenuEntity>> getMenus() async {
    final response = await _api.getList('/menus');
    return response
        .map(NavigationMenuModel.fromJson)
        .whereType<NavigationMenuModel>()
        .toList();
  }
}
