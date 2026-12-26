import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_cache.dart';
import '../../domain/entities/drawer_item_entity.dart';
import '../../domain/repositories/drawer_repository.dart';
import '../models/drawer_item_model.dart';

class DrawerRepositoryImpl implements DrawerRepository {
  static const _cacheKey = 'drawer-items';

  final ApiClient _api;
  final LocalCache _cache;

  DrawerRepositoryImpl({ApiClient? api, LocalCache? cache})
    : _api = api ?? ApiClient(),
      _cache = cache ?? LocalCache();

  /// GET /drawer-items da `rppay_api`. Itens inválidos ou de tipos
  /// desconhecidos são descartados pelo [DrawerItemModel.fromJson]. A
  /// resposta crua é salva, para que uma versão nova do app a interprete do
  /// seu jeito.
  @override
  Future<List<DrawerItemEntity>> getItems() async {
    final response = await _api.getList('/drawer-items');
    await _cache.writeList(_cacheKey, response);
    return _parse(response);
  }

  @override
  Future<List<DrawerItemEntity>?> getCachedItems() async {
    final cached = await _cache.readList(_cacheKey);
    return cached == null ? null : _parse(cached);
  }

  static List<DrawerItemEntity> _parse(List<Map<String, dynamic>> json) =>
      json.map(DrawerItemModel.fromJson).whereType<DrawerItemModel>().toList();
}
