import '../../../../core/network/api_client.dart';
import '../../../../core/preview/preview_mode.dart';
import '../../../../core/storage/local_cache.dart';
import '../../domain/entities/navigation_menu_entity.dart';
import '../../domain/repositories/navigation_repository.dart';
import '../models/navigation_menu_model.dart';

class NavigationRepositoryImpl implements NavigationRepository {
  static const _cacheKey = 'menus';

  final ApiClient _api;
  final LocalCache _cache;

  /// Token de pré-visualização do rascunho (simulador do admin); `null` no
  /// uso normal. Ver [PreviewMode].
  final String? _previewToken;

  NavigationRepositoryImpl({
    ApiClient? api,
    LocalCache? cache,
    String? previewToken,
  }) : _api = api ?? ApiClient(),
       _cache = cache ?? LocalCache(),
       _previewToken = previewToken ?? PreviewMode.token;

  /// GET /menus da `rppay_api`. Menus inválidos ou de tipos desconhecidos
  /// são descartados pelo [NavigationMenuModel.fromJson]. A resposta crua é
  /// salva, para que uma versão nova do app a interprete do seu jeito.
  @override
  ///
  /// Na pré-visualização, pede o rascunho (`?preview=<token>`) e não grava
  /// no cache; token vencido vira [PreviewExpiredException].
  Future<List<NavigationMenuEntity>> getMenus() async {
    final preview = _previewToken;
    final List<Map<String, dynamic>> response;
    try {
      response = await _api.getList(PreviewMode.withToken('/menus', preview));
    } on ApiException catch (e) {
      if (preview != null && e.statusCode == 401) {
        throw const PreviewExpiredException();
      }
      rethrow;
    }
    if (preview == null) await _cache.writeList(_cacheKey, response);
    return _parse(response);
  }

  /// Na pré-visualização não há cache: sempre `null`.
  @override
  Future<List<NavigationMenuEntity>?> getCachedMenus() async {
    if (_previewToken != null) return null;
    final cached = await _cache.readList(_cacheKey);
    return cached == null ? null : _parse(cached);
  }

  static List<NavigationMenuEntity> _parse(List<Map<String, dynamic>> json) =>
      json
          .map(NavigationMenuModel.fromJson)
          .whereType<NavigationMenuModel>()
          .toList();
}
