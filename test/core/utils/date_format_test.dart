import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/utils/date_format.dart';

void main() {
  final now = DateTime(2026, 12, 27, 18);

  test('dateTime: dia/mês/ano às hora:minuto', () {
    expect(
      DateFormatBr.dateTime(DateTime(2026, 1, 5, 9, 7)),
      '05/01/2026 às 09:07',
    );
  });

  test('relative: hoje, ontem ou a data', () {
    expect(
      DateFormatBr.relative(DateTime(2026, 12, 27, 14, 5), now: now),
      'Hoje, 14:05',
    );
    expect(
      DateFormatBr.relative(DateTime(2026, 12, 26, 23, 59), now: now),
      'Ontem, 23:59',
    );
    expect(
      DateFormatBr.relative(DateTime(2026, 12, 20, 10), now: now),
      '20/12/2026',
    );
  });
}
