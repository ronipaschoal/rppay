import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/utils/idempotency_key.dart';

void main() {
  test('gera um UUID v4', () {
    final key = newIdempotencyKey();
    expect(
      key,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
  });

  test('cada chamada gera uma chave diferente', () {
    final keys = {for (var i = 0; i < 100; i++) newIdempotencyKey()};
    expect(keys, hasLength(100));
  });

  test('com o mesmo Random, a mesma chave', () {
    expect(newIdempotencyKey(Random(1)), newIdempotencyKey(Random(1)));
  });
}
