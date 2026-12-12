import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/drawer/data/models/drawer_item_model.dart';
import 'package:rppay/features/drawer/domain/entities/drawer_item_entity.dart';

void main() {
  group('DrawerItemModel.fromJson', () {
    test('converte um item com ação e cor', () {
      final model = DrawerItemModel.fromJson({
        'kind': 'item',
        'label': 'Site',
        'icon': 'public',
        'color': '#1E88E5',
        'action': 'external_link',
        'actionValue': 'https://ronipaschoal.com.br',
      });

      expect(model?.kind, DrawerItemKind.item);
      expect(model?.label, 'Site');
      expect(model?.icon, 'public');
      expect(model?.color, '#1E88E5');
      expect(model?.action, DrawerItemAction.externalLink);
      expect(model?.actionValue, 'https://ronipaschoal.com.br');
    });

    test('logout não precisa de actionValue', () {
      final model = DrawerItemModel.fromJson({
        'kind': 'item',
        'label': 'Sair',
        'icon': 'logout',
        'action': 'logout',
      });

      expect(model?.action, DrawerItemAction.logout);
      expect(model?.actionValue, isNull);
    });

    test('converte seção e divisor', () {
      final section = DrawerItemModel.fromJson({
        'kind': 'section',
        'label': 'Conta',
      });
      final divider = DrawerItemModel.fromJson({'kind': 'divider'});

      expect(section?.kind, DrawerItemKind.section);
      expect(section?.label, 'Conta');
      expect(divider?.kind, DrawerItemKind.divider);
    });

    test('ignora cor fora do formato #RRGGBB', () {
      final model = DrawerItemModel.fromJson({
        'kind': 'section',
        'label': 'Conta',
        'color': 'red',
      });

      expect(model?.color, isNull);
    });

    test('retorna null para itens inválidos ou desconhecidos', () {
      expect(DrawerItemModel.fromJson({'kind': 'novo_tipo'}), isNull);
      expect(DrawerItemModel.fromJson({'kind': 'section'}), isNull);
      expect(
        DrawerItemModel.fromJson({
          'kind': 'item',
          'label': 'X',
          'icon': 'x',
          'action': 'acao_nova',
          'actionValue': 'y',
        }),
        isNull,
      );
      expect(
        DrawerItemModel.fromJson({
          'kind': 'item',
          'label': 'X',
          'icon': 'x',
          'action': 'tab',
        }),
        isNull,
        reason: 'tab exige actionValue',
      );
    });
  });
}
