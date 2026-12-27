import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_cache.dart';
import '../../../drawer/data/repositories/drawer_repository_impl.dart';
import '../../../drawer/domain/entities/drawer_item_entity.dart';
import '../../../drawer/domain/repositories/drawer_repository.dart';
import '../../domain/repositories/items_source_repository.dart';
import 'items_source_resolver.dart';

/// Itens do menu lateral no build dev, lidos da origem escolhida no selo
/// (ver [ItemsSourceResolver]). Em dev é o [DrawerRepositoryImpl] normal;
/// a produção publicada usa um cache separado (`cache:prod:drawer-items`) e o
/// rascunho não usa cache.
class ItemsSourceDrawerRepository implements DrawerRepository {
  final ItemsSourceResolver _resolver;
  final DrawerRepository _dev;
  final ApiClient _productionApi;
  final LocalCache _productionCache;

  ItemsSourceDrawerRepository({
    required ItemsSourceRepository source,
    DrawerRepository? dev,
    ApiClient? productionApi,
    LocalCache? productionCache,
  }) : _resolver = ItemsSourceResolver(source),
       _dev = dev ?? DrawerRepositoryImpl(),
       _productionApi =
           productionApi ?? ApiClient(baseUrl: ApiClient.productionBaseUrl),
       _productionCache =
           productionCache ?? const LocalCache(namespace: 'prod:');

  DrawerRepository _production(String? previewToken) => DrawerRepositoryImpl(
    api: _productionApi,
    cache: _productionCache,
    previewToken: previewToken,
  );

  @override
  Future<List<DrawerItemEntity>> getItems() => _resolver.run(
    dev: _dev.getItems,
    production: (token) => _production(token).getItems(),
  );

  @override
  Future<List<DrawerItemEntity>?> getCachedItems() => _resolver.cached(
    dev: _dev.getCachedItems,
    production: _production(null).getCachedItems,
  );
}
