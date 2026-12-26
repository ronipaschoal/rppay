import '../../../../core/network/api_client.dart';
import '../../../../core/preview/preview_mode.dart';
import '../../../../core/storage/local_cache.dart';
import '../../domain/entities/drawer_item_entity.dart';
import '../../domain/repositories/drawer_repository.dart';
import '../models/drawer_item_model.dart';

class DrawerRepositoryImpl implements DrawerRepository {
  static const _cacheKey = 'drawer-items';

  final ApiClient _api;
  final LocalCache _cache;

  /// Token de pré-visualização do rascunho (simulador do admin); `null` no
  /// uso normal. Ver [PreviewMode].
  final String? _previewToken;

  DrawerRepositoryImpl({
    ApiClient? api,
    LocalCache? cache,
    String? previewToken,
  }) : _api = api ?? ApiClient(),
       _cache = cache ?? LocalCache(),
       _previewToken = previewToken ?? PreviewMode.token;

  /// GET /drawer-items da `rppay_api`. Itens inválidos ou de tipos
  /// desconhecidos são descartados pelo [DrawerItemModel.fromJson]. A
  /// resposta crua é salva, para que uma versão nova do app a interprete do
  /// seu jeito.
  @override
  ///
  /// Na pré-visualização, pede o rascunho (`?preview=<token>`) e não grava
  /// no cache; token vencido vira [PreviewExpiredException].
  Future<List<DrawerItemEntity>> getItems() async {
    final preview = _previewToken;
    final List<Map<String, dynamic>> response;
    try {
      response = await _api.getList(
        PreviewMode.withToken('/drawer-items', preview),
      );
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
  Future<List<DrawerItemEntity>?> getCachedItems() async {
    if (_previewToken != null) return null;
    final cached = await _cache.readList(_cacheKey);
    return cached == null ? null : _parse(cached);
  }

  static List<DrawerItemEntity> _parse(List<Map<String, dynamic>> json) =>
      json.map(DrawerItemModel.fromJson).whereType<DrawerItemModel>().toList();
}
