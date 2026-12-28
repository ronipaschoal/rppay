/// Tipos de falha de autenticação, já traduzidos do status da API.
enum AuthFailureType {
  /// 422: dados inválidos (ver [AuthFailure.fields]).
  invalidInput,

  /// 401: e-mail/senha errados no login, ou token inválido/expirado.
  unauthorized,

  /// 403: senha da conta errada ao confirmar uma ação (ex.: excluir a
  /// conta). A sessão continua valendo.
  wrongPassword,

  /// 409: já existe uma conta com o e-mail.
  emailTaken,

  /// 429: muitas tentativas seguidas.
  tooManyRequests,

  /// Sem resposta do servidor (sem internet, tempo esgotado...).
  network,

  /// Qualquer outro erro do servidor.
  server,
}

/// Falha ao entrar, cadastrar ou validar a sessão.
class AuthFailure implements Exception {
  final AuthFailureType type;

  /// Mensagem para mostrar ao usuário.
  final String message;

  /// Erros por campo (`name`, `email`, `password`), quando a API os informa.
  final Map<String, String> fields;

  const AuthFailure(this.type, this.message, {this.fields = const {}});

  @override
  String toString() => message;
}
