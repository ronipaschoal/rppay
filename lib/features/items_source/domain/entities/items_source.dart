/// De onde vêm os menus da barra inferior e os itens do menu lateral no build
/// dev (o resto do app sempre usa a API de dev).
enum ItemsSource {
  /// API de dev (o normal).
  dev('DEV'),

  /// Versão publicada da API de produção.
  prod('PROD'),

  /// Rascunho da API de produção (exige login de admin de produção).
  draft('DRAFT');

  /// Texto do selo.
  final String label;

  const ItemsSource(this.label);

  /// Origem pelo [name] salvo; `null` se desconhecido.
  static ItemsSource? byName(String? name) {
    for (final source in values) {
      if (source.name == name) return source;
    }
    return null;
  }
}
