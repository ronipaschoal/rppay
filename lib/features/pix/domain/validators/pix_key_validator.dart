import '../../../account/domain/entities/pix_key_type.dart';

/// Validação das chaves Pix no aparelho, com as mesmas regras e mensagens da
/// API (`PixKeys` na `rppay_api`): CPF e CNPJ com dígitos verificadores,
/// e-mail, celular brasileiro (+55) e chave aleatória (UUID).
abstract final class PixKeyValidator {
  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Tamanho máximo de uma chave e-mail no Pix.
  static const maxEmailLength = 77;

  /// Mensagem de erro para mostrar no campo, ou `null` se a chave vale.
  static String? validate(PixKeyType type, String? value) {
    if (value == null || value.trim().isEmpty) return 'Informe a chave Pix';
    if (normalize(type, value) != null) return null;
    return switch (type) {
      PixKeyType.cpf => 'CPF inválido',
      PixKeyType.cnpj => 'CNPJ inválido',
      PixKeyType.email => 'E-mail inválido',
      PixKeyType.phone => 'Celular inválido (use +55, DDD e o número)',
      PixKeyType.random => 'Chave aleatória inválida',
    };
  }

  /// Chave como a API guarda (`52998224725`, `+5511987654321`, e-mail e
  /// UUID em minúsculas), ou `null` se for inválida.
  static String? normalize(PixKeyType type, String value) {
    final key = value.trim();
    switch (type) {
      case PixKeyType.cpf:
      case PixKeyType.cnpj:
        if (!RegExp(r'^[\d.\-/ ]+$').hasMatch(key)) return null;
        final digits = key.replaceAll(RegExp(r'\D'), '');
        final valid = type == PixKeyType.cpf
            ? isValidCpf(digits)
            : isValidCnpj(digits);
        return valid ? digits : null;
      case PixKeyType.email:
        final email = key.toLowerCase();
        return email.length <= maxEmailLength && _email.hasMatch(email)
            ? email
            : null;
      case PixKeyType.phone:
        if (!RegExp(r'^\+?[\d ()\-]+$').hasMatch(key)) return null;
        var digits = key.replaceAll(RegExp(r'\D'), '');
        if (digits.length == 11 && !key.startsWith('+')) digits = '55$digits';
        return RegExp(r'^55[1-9][1-9]9\d{8}$').hasMatch(digits)
            ? '+$digits'
            : null;
      case PixKeyType.random:
        return _uuid.hasMatch(key) ? key.toLowerCase() : null;
    }
  }

  static bool isValidCpf(String digits) {
    if (!RegExp(r'^\d{11}$').hasMatch(digits) ||
        RegExp(r'^(\d)\1{10}$').hasMatch(digits)) {
      return false;
    }
    final d = digits.split('').map(int.parse).toList();
    for (var length = 9; length <= 10; length++) {
      var sum = 0;
      for (var i = 0; i < length; i++) {
        sum += d[i] * (length + 1 - i);
      }
      if ((sum * 10) % 11 % 10 != d[length]) return false;
    }
    return true;
  }

  static bool isValidCnpj(String digits) {
    if (!RegExp(r'^\d{14}$').hasMatch(digits) ||
        RegExp(r'^(\d)\1{13}$').hasMatch(digits)) {
      return false;
    }
    final d = digits.split('').map(int.parse).toList();
    for (final length in [12, 13]) {
      var sum = 0;
      var weight = length - 7;
      for (var i = 0; i < length; i++) {
        sum += d[i] * weight;
        weight = weight == 2 ? 9 : weight - 1;
      }
      final check = sum % 11 < 2 ? 0 : 11 - sum % 11;
      if (check != d[length]) return false;
    }
    return true;
  }
}
