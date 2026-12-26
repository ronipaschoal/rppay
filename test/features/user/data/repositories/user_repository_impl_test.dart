import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/auth/domain/entities/auth_user_entity.dart';
import 'package:rppay/features/user/data/repositories/user_repository_impl.dart';

void main() {
  group('UserRepositoryImpl', () {
    test(
      'getUser usa o nome da conta logada e simula agência e conta',
      () async {
        const account = AuthUserEntity(
          id: 42,
          name: 'Maria da Silva',
          email: 'maria@example.com',
        );

        final user = await UserRepositoryImpl(account: account).getUser();

        expect(user.name, 'Maria da Silva');
        expect(user.firstName, 'Maria');
        expect(user.agency, '0001');
        expect(user.account, '000042-2');
      },
    );
  });
}
