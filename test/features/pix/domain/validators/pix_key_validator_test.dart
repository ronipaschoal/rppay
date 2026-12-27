import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/account/domain/entities/pix_key_type.dart';
import 'package:rppay/features/pix/domain/validators/pix_key_validator.dart';

void main() {
  group('PixKeyValidator (mesmas regras da API)', () {
    test('CPF com dígitos verificadores', () {
      expect(
        PixKeyValidator.normalize(PixKeyType.cpf, '529.982.247-25'),
        '52998224725',
      );
      expect(
        PixKeyValidator.validate(PixKeyType.cpf, '529.982.247-24'),
        'CPF inválido',
      );
      expect(
        PixKeyValidator.validate(PixKeyType.cpf, '111.111.111-11'),
        'CPF inválido',
      );
      expect(
        PixKeyValidator.validate(PixKeyType.cpf, '5299822472'),
        'CPF inválido',
      );
      expect(PixKeyValidator.validate(PixKeyType.cpf, 'abc'), 'CPF inválido');
    });

    test('CNPJ com dígitos verificadores', () {
      expect(
        PixKeyValidator.normalize(PixKeyType.cnpj, '11.222.333/0001-81'),
        '11222333000181',
      );
      expect(
        PixKeyValidator.validate(PixKeyType.cnpj, '11.222.333/0001-80'),
        'CNPJ inválido',
      );
    });

    test('e-mail em minúsculas e até 77 caracteres', () {
      expect(
        PixKeyValidator.normalize(PixKeyType.email, ' Ana@Example.COM '),
        'ana@example.com',
      );
      expect(
        PixKeyValidator.validate(PixKeyType.email, 'ana@'),
        'E-mail inválido',
      );
      expect(
        PixKeyValidator.validate(PixKeyType.email, '${'a' * 70}@example.com'),
        'E-mail inválido',
      );
    });

    test('celular brasileiro, com ou sem +55', () {
      expect(
        PixKeyValidator.normalize(PixKeyType.phone, '+55 (11) 98765-4321'),
        '+5511987654321',
      );
      expect(
        PixKeyValidator.normalize(PixKeyType.phone, '21987654321'),
        '+5521987654321',
      );
      const message = 'Celular inválido (use +55, DDD e o número)';
      expect(
        PixKeyValidator.validate(PixKeyType.phone, '+1 555 123 4567'),
        message,
      );
      expect(
        PixKeyValidator.validate(PixKeyType.phone, '+55 11 3456-7890'),
        message,
      );
    });

    test('chave aleatória (UUID)', () {
      expect(
        PixKeyValidator.normalize(
          PixKeyType.random,
          '123E4567-E89B-12D3-A456-426614174000',
        ),
        '123e4567-e89b-12d3-a456-426614174000',
      );
      expect(
        PixKeyValidator.validate(PixKeyType.random, '123e4567-e89b'),
        'Chave aleatória inválida',
      );
    });

    test('chave vazia', () {
      expect(
        PixKeyValidator.validate(PixKeyType.email, '  '),
        'Informe a chave Pix',
      );
      expect(
        PixKeyValidator.validate(PixKeyType.cpf, null),
        'Informe a chave Pix',
      );
    });
  });
}
