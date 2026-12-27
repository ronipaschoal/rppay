import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_cache.dart';
import '../../../navigation/data/repositories/navigation_repository_impl.dart';
import '../../../navigation/domain/entities/navigation_menu_entity.dart';
import '../../../navigation/domain/repositories/navigation_repository.dart';
import '../../domain/repositories/items_source_repository.dart';
import 'items_source_resolver.dart';

/// Menus da barra inferior no build dev, lidos da origem escolhida no selo
/// (ver [ItemsSourceResolver]). Em dev é o [NavigationRepositoryImpl] normal;
/// a produção publicada usa um cache separado (`cache:prod:menus`) e o
/// rascunho não usa cache.
class ItemsSourceNavigationRepository implements NavigationRepository {
  final ItemsSourceResolver _resolver;
  final NavigationRepository _dev;
  final ApiClient _productionApi;
  final LocalCache _productionCache;

  ItemsSourceNavigationRepository({
    required ItemsSourceRepository source,
    NavigationRepository? dev,
    ApiClient? productionApi,
    LocalCache? productionCache,
  }) : _resolver = ItemsSourceResolver(source),
       _dev = dev ?? NavigationRepositoryImpl(),
       _productionApi =
           productionApi ?? ApiClient(baseUrl: ApiClient.productionBaseUrl),
       _productionCache =
           productionCache ?? const LocalCache(namespace: 'prod:');

  NavigationRepository _production(String? previewToken) =>
      NavigationRepositoryImpl(
        api: _productionApi,
        cache: _productionCache,
        previewToken: previewToken,
      );

  @override
  Future<List<NavigationMenuEntity>> getMenus() => _resolver.run(
    dev: _dev.getMenus,
    production: (token) => _production(token).getMenus(),
  );

  @override
  Future<List<NavigationMenuEntity>?> getCachedMenus() => _resolver.cached(
    dev: _dev.getCachedMenus,
    production: _production(null).getCachedMenus,
  );
}
