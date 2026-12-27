/// Tipos de chave Pix aceitos pela API (`keyType`).
enum PixKeyType {
  cpf('cpf', 'CPF'),
  cnpj('cnpj', 'CNPJ'),
  email('email', 'E-mail'),
  phone('phone', 'Celular'),
  random('random', 'Chave aleatória');

  /// Valor usado na API.
  final String apiValue;

  /// Nome para mostrar ao usuário.
  final String label;

  const PixKeyType(this.apiValue, this.label);

  /// Tipo a partir do valor da API, ou `null` se desconhecido.
  static PixKeyType? fromApi(Object? value) {
    for (final type in values) {
      if (type.apiValue == value) return type;
    }
    return null;
  }

  /// Chave como a API guarda (só dígitos no CPF/CNPJ, `+55...` no celular)
  /// formatada para leitura: `529.982.247-25`, `+55 (11) 98765-4321`...
  String format(String key) {
    switch (this) {
      case PixKeyType.cpf when RegExp(r'^\d{11}$').hasMatch(key):
        return '${key.substring(0, 3)}.${key.substring(3, 6)}.'
            '${key.substring(6, 9)}-${key.substring(9)}';
      case PixKeyType.cnpj when RegExp(r'^\d{14}$').hasMatch(key):
        return '${key.substring(0, 2)}.${key.substring(2, 5)}.'
            '${key.substring(5, 8)}/${key.substring(8, 12)}-${key.substring(12)}';
      case PixKeyType.phone when RegExp(r'^\+55\d{11}$').hasMatch(key):
        return '+55 (${key.substring(3, 5)}) ${key.substring(5, 10)}-'
            '${key.substring(10)}';
      default:
        return key;
    }
  }
}
