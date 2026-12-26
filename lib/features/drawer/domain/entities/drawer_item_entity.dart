import 'package:equatable/equatable.dart';

enum DrawerItemKind {
  /// Linha clicável, com [DrawerItemEntity.action].
  item,

  /// Título de um grupo de itens.
  section,

  /// Linha divisória.
  divider,
}

enum DrawerItemAction {
  /// Troca para a aba da página nativa de rota [DrawerItemEntity.actionValue].
  tab,

  /// Abre a url [DrawerItemEntity.actionValue] numa webview do app.
  webview,

  /// Abre a url [DrawerItemEntity.actionValue] fora do app.
  externalLink,

  /// Mostra a mensagem [DrawerItemEntity.actionValue].
  snackbar,

  /// Sai da conta.
  logout,
}

class DrawerItemEntity extends Equatable {
  final DrawerItemKind kind;

  /// Preenchido em `item` e `section`.
  final String? label;

  /// Nome do ícone (só em `item`); o app traduz para um ícone conhecido.
  final String? icon;

  /// Cor do ícone e do texto em `#RRGGBB`; `null` usa a cor padrão.
  final String? color;

  /// Preenchido em `item`.
  final DrawerItemAction? action;

  /// Rota, url ou mensagem, conforme [action]; `null` em `logout`.
  final String? actionValue;

  const DrawerItemEntity({
    required this.kind,
    this.label,
    this.icon,
    this.color,
    this.action,
    this.actionValue,
  });

  @override
  List<Object?> get props => [kind, label, icon, color, action, actionValue];
}
