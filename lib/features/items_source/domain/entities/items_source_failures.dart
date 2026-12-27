/// O login no admin de produção falhou; [message] já vem pronta para a tela.
class AdminLoginFailure implements Exception {
  final String message;

  const AdminLoginFailure(this.message);

  @override
  String toString() => message;
}

/// Não há sessão de admin de produção válida (nunca entrou, venceu ou a API
/// a recusou): é preciso entrar de novo para ver o rascunho.
class AdminSessionExpiredException implements Exception {
  static const text =
      'Sessão do admin de produção expirada — toque no selo DRAFT e entre de novo';

  final String message;

  const AdminSessionExpiredException([this.message = text]);

  @override
  String toString() => message;
}
