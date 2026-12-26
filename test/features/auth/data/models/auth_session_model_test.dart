import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/auth/data/models/auth_session_model.dart';

const _json = {
  'token': 'abc',
  'expiresAt': '2027-01-25T12:00:00Z',
  'user': {'id': 1, 'name': 'Maria da Silva', 'email': 'maria@example.com'},
};

void main() {
  group('AuthSessionModel', () {
    test('fromJson lê a resposta da API e toJson volta ao mesmo formato', () {
      final session = AuthSessionModel.fromJson(_json);

      expect(session.token, 'abc');
      expect(session.expiresAt, DateTime.utc(2027, 1, 25, 12));
      expect(session.user.name, 'Maria da Silva');
      expect(session.toJson(), {
        ..._json,
        'expiresAt': '2027-01-25T12:00:00.000Z',
      });
      expect(AuthSessionModel.fromJson(session.toJson()), session);
    });

    test('isExpiredAt compara com a validade', () {
      final session = AuthSessionModel.fromJson(_json);

      expect(session.isExpiredAt(DateTime.utc(2027, 1, 25, 11)), isFalse);
      expect(session.isExpiredAt(DateTime.utc(2027, 1, 25, 12)), isTrue);
    });

    test('campos faltando ou com tipo errado lançam FormatException', () {
      for (final json in [
        {..._json, 'token': ''},
        {..._json, 'expiresAt': 'ontem'},
        {..._json, 'user': null},
        {
          ..._json,
          'user': {'id': '1', 'name': 'Maria', 'email': 'm@x.com'},
        },
      ]) {
        expect(
          () => AuthSessionModel.fromJson(json),
          throwsFormatException,
          reason: '$json',
        );
      }
    });
  });
}
