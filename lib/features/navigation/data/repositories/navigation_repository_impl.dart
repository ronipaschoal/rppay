import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_cache.dart';
import '../../domain/entities/navigation_menu_entity.dart';
import '../../domain/repositories/navigation_repository.dart';
import '../models/navigation_menu_model.dart';

class NavigationRepositoryImpl implements NavigationRepository {
  static const _cacheKey = 'menus';

  final ApiClient _api;
  final LocalCache _cache;

  NavigationRepositoryImpl({ApiClient? api, LocalCache? cache})
    : _api = api ?? ApiClient(),
      _cache = cache ?? LocalCache();

  /// GET /menus da `rppay_api`. Menus inválidos ou de tipos desconhecidos
  /// são descartados pelo [NavigationMenuModel.fromJson]. A resposta crua é
  /// salva, para que uma versão nova do app a interprete do seu jeito.
  @override
  Future<List<NavigationMenuEntity>> getMenus() async {
    final response = await _api.getList('/menus');
    await _cache.writeList(_cacheKey, response);
    return _parse(response);
  }

  @override
  Future<List<NavigationMenuEntity>?> getCachedMenus() async {
    final cached = await _cache.readList(_cacheKey);
    return cached == null ? null : _parse(cached);
  }

  static List<NavigationMenuEntity> _parse(List<Map<String, dynamic>> json) =>
      json
          .map(NavigationMenuModel.fromJson)
          .whereType<NavigationMenuModel>()
          .toList();
}
