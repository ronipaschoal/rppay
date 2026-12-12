import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/user/domain/entities/user_entity.dart';

void main() {
  group('UserEntity', () {
    test('firstName retorna o primeiro nome, ignorando espaços extras', () {
      const user = UserEntity(
        name: '  Maria   da Silva ',
        agency: '0001',
        account: '123456-7',
      );

      expect(user.firstName, 'Maria');
    });

    group('fillUrlPlaceholders', () {
      const user = UserEntity(
        name: 'Maria da Silva',
        agency: '0001',
        account: '123456-7',
      );

      test('troca os marcadores conhecidos, codificados para url', () {
        expect(
          user.fillUrlPlaceholders(
            'https://x.com/?n={user.name}&f={user.firstName}'
            '&a={user.agency}&c={user.account}',
          ),
          'https://x.com/?n=Maria%20da%20Silva&f=Maria&a=0001&c=123456-7',
        );
      });

      test('devolve a url igual quando não há marcadores', () {
        expect(user.fillUrlPlaceholders('https://x.com'), 'https://x.com');
      });

      test('devolve null com marcador desconhecido', () {
        expect(user.fillUrlPlaceholders('https://x.com/{user.cpf}'), isNull);
      });
    });
  });
}
