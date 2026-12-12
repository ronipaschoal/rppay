import '../../domain/entities/drawer_item_entity.dart';

class DrawerItemModel extends DrawerItemEntity {
  const DrawerItemModel({
    required super.kind,
    super.label,
    super.icon,
    super.color,
    super.action,
    super.actionValue,
  });

  static const _actions = {
    'tab': DrawerItemAction.tab,
    'webview': DrawerItemAction.webview,
    'external_link': DrawerItemAction.externalLink,
    'snackbar': DrawerItemAction.snackbar,
    'logout': DrawerItemAction.logout,
  };

  static final _color = RegExp(r'^#[0-9a-fA-F]{6}$');

  /// Retorna `null` quando o item é inválido ou o `kind`/`action` não é
  /// conhecido por esta versão do app, permitindo que o backend envie novos
  /// tipos sem quebrar clientes antigos.
  static DrawerItemModel? fromJson(Map<String, dynamic> json) {
    final kind = DrawerItemKind.values.asNameMap()[json['kind']];
    final label = json['label'];
    final icon = json['icon'];
    final rawColor = json['color'];
    final color = rawColor is String && _color.hasMatch(rawColor)
        ? rawColor
        : null;
    final action = _actions[json['action']];
    final actionValue = json['actionValue'];

    return switch ((kind, label)) {
      (DrawerItemKind.divider, _) => const DrawerItemModel(
        kind: DrawerItemKind.divider,
      ),
      (DrawerItemKind.section, String label) => DrawerItemModel(
        kind: DrawerItemKind.section,
        label: label,
        color: color,
      ),
      (DrawerItemKind.item, String label)
          when icon is String &&
              action != null &&
              (action == DrawerItemAction.logout || actionValue is String) =>
        DrawerItemModel(
          kind: DrawerItemKind.item,
          label: label,
          icon: icon,
          color: color,
          action: action,
          actionValue: action == DrawerItemAction.logout
              ? null
              : actionValue as String,
        ),
      _ => null,
    };
  }
}
