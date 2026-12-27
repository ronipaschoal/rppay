/// Datas no padrão brasileiro, no fuso do aparelho.
abstract final class DateFormatBr {
  static String _two(int n) => n.toString().padLeft(2, '0');

  /// `27/12/2026 às 14:05`.
  static String dateTime(DateTime date) {
    final local = date.toLocal();
    return '${_two(local.day)}/${_two(local.month)}/${local.year} '
        'às ${_two(local.hour)}:${_two(local.minute)}';
  }

  /// Para o extrato: `Hoje, 14:05`, `Ontem, 09:30` ou `17/08/2026`.
  static String relative(DateTime date, {DateTime? now}) {
    final local = date.toLocal();
    final today = (now ?? DateTime.now()).toLocal();
    final day = DateTime(local.year, local.month, local.day);
    // Em horas e arredondado: um dia com horário de verão tem 23 ou 25.
    final diff =
        (DateTime(today.year, today.month, today.day).difference(day).inHours /
                24)
            .round();
    final time = '${_two(local.hour)}:${_two(local.minute)}';
    return switch (diff) {
      0 => 'Hoje, $time',
      1 => 'Ontem, $time',
      _ => '${_two(local.day)}/${_two(local.month)}/${local.year}',
    };
  }
}
