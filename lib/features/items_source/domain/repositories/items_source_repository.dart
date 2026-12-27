import '../entities/items_source.dart';

/// Origem dos itens (menus e drawer) do build dev e a sessão de admin de
/// produção usada para ver o rascunho.
abstract class ItemsSourceRepository {
  /// Origem escolhida (salva no aparelho); [ItemsSource.dev] se nenhuma.
  Future<ItemsSource> getSource();

  /// Salva a origem escolhida.
  Future<void> saveSource(ItemsSource source);

  /// Se há uma sessão de admin de produção dentro da validade.
  Future<bool> hasAdminSession();

  /// Entra no admin de produção e guarda só o token (nunca a senha). Falhas
  /// viram `AdminLoginFailure`, com a mensagem para a tela.
  Future<void> loginAdmin({required String username, required String password});

  /// Sai do admin de produção e apaga o token.
  Future<void> logoutAdmin();

  /// Token de pré-visualização do rascunho de produção. Reaproveita o atual
  /// enquanto não estiver perto de vencer, a menos que [renew]. Sem sessão de
  /// admin válida (ou se a API recusá-la), lança
  /// `AdminSessionExpiredException` e avisa em [adminSessionExpired].
  Future<String> previewToken({bool renew = false});

  /// Avisa quando a sessão de admin de produção deixa de valer.
  Stream<void> get adminSessionExpired;
}
