import '../../../../core/preview/preview_mode.dart';
import '../../domain/entities/items_source.dart';
import '../../domain/entities/items_source_failures.dart';
import '../../domain/repositories/items_source_repository.dart';

/// Faz uma leitura de itens na origem escolhida: [dev] na API de dev, ou
/// [production] na de produção (com o token de pré-visualização no rascunho,
/// `null` na versão publicada). No rascunho, um token recusado (401) é
/// renovado uma vez; sem sessão de admin, vira [PreviewExpiredException] com
/// o aviso para entrar de novo (os cubits mostram a mensagem como está).
class ItemsSourceResolver {
  final ItemsSourceRepository source;

  const ItemsSourceResolver(this.source);

  Future<T> run<T>({
    required Future<T> Function() dev,
    required Future<T> Function(String? previewToken) production,
  }) async {
    switch (await source.getSource()) {
      case ItemsSource.dev:
        return dev();
      case ItemsSource.prod:
        return production(null);
      case ItemsSource.draft:
        final token = await _previewToken();
        try {
          return await production(token);
        } on PreviewExpiredException {
          return production(await _previewToken(renew: true));
        }
    }
  }

  /// Leitura do cache na origem escolhida: o de dev, o separado da produção
  /// publicada ou nenhum (`null`) no rascunho.
  Future<T?> cached<T>({
    required Future<T?> Function() dev,
    required Future<T?> Function() production,
  }) async => switch (await source.getSource()) {
    ItemsSource.dev => await dev(),
    ItemsSource.prod => await production(),
    ItemsSource.draft => null,
  };

  Future<String> _previewToken({bool renew = false}) async {
    try {
      return await source.previewToken(renew: renew);
    } on AdminSessionExpiredException catch (e) {
      throw PreviewExpiredException(e.message);
    }
  }
}
