/// Páginas públicas exigidas pelo Google Play (servidas pelo próprio site do
/// app, a partir de `web/`) e o e-mail de contato.
abstract final class LegalLinks {
  static const contactEmail = 'contato@ronipaschoal.com.br';

  static final privacyPolicy = Uri.parse(
    'https://rppay.ronipaschoal.com.br/privacy.html',
  );

  static final deleteAccount = Uri.parse(
    'https://rppay.ronipaschoal.com.br/delete-account.html',
  );
}
