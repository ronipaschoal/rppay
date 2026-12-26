import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String name;
  final String agency;
  final String account;

  const UserEntity({
    required this.name,
    required this.agency,
    required this.account,
  });

  String get firstName => name.trim().split(RegExp(r'\s+')).first;

  static final _placeholder = RegExp(r'\{([\w.]+)\}');

  /// Troca os marcadores `{user.name}`, `{user.firstName}`, `{user.agency}` e
  /// `{user.account}` de [url] pelos dados do usuário, codificados para url.
  /// Retorna `null` se a url tiver um marcador desconhecido.
  String? fillUrlPlaceholders(String url) {
    final values = {
      'user.name': name,
      'user.firstName': firstName,
      'user.agency': agency,
      'user.account': account,
    };
    final placeholders = _placeholder.allMatches(url).map((m) => m[1]);
    if (!placeholders.every(values.containsKey)) return null;

    return url.replaceAllMapped(
      _placeholder,
      (m) => Uri.encodeComponent(values[m[1]]!),
    );
  }

  @override
  List<Object?> get props => [name, agency, account];
}
