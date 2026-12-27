/// Tipos de falha das rotas da conta, já traduzidos do status da API.
enum AccountFailureType {
  /// 422: dados inválidos ou "Saldo insuficiente" (ver [AccountFailure.fields]).
  invalidInput,

  /// 401: sem sessão, ou token expirado/revogado (volta para o login).
  unauthorized,

  /// 403: senha errada na confirmação do Pix.
  wrongPassword,

  /// 429: muitas senhas erradas seguidas.
  tooManyRequests,

  /// 404: transação que não existe ou não é do usuário.
  notFound,

  /// Sem resposta do servidor (sem internet, tempo esgotado...): não dá para
  /// saber se a operação foi aplicada; repetir com a mesma Idempotency-Key é
  /// seguro.
  network,

  /// Qualquer outro erro do servidor.
  server,
}

/// Falha ao ler o saldo/extrato, depositar ou enviar um Pix.
class AccountFailure implements Exception {
  final AccountFailureType type;

  /// Mensagem para mostrar ao usuário.
  final String message;

  /// Erros por campo (`amountCents`, `key`, `password`...), quando a API os
  /// informa.
  final Map<String, String> fields;

  const AccountFailure(this.type, this.message, {this.fields = const {}});

  @override
  String toString() => message;
}
