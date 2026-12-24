import '../../../../core/network/api_client.dart';
import '../../domain/entities/drawer_item_entity.dart';
import '../../domain/repositories/drawer_repository.dart';
import '../models/drawer_item_model.dart';

class DrawerRepositoryImpl implements DrawerRepository {
  final ApiClient _api;

  DrawerRepositoryImpl({ApiClient? api}) : _api = api ?? ApiClient();

  /// GET /drawer-items da `rppay_api`. Itens inválidos ou de tipos
  /// desconhecidos são descartados pelo [DrawerItemModel.fromJson].
  @override
  Future<List<DrawerItemEntity>> getItems() async {
    final response = await _api.getList('/drawer-items');
    return response
        .map(DrawerItemModel.fromJson)
        .whereType<DrawerItemModel>()
        .toList();
  }
}
