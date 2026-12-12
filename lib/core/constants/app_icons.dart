import 'package:flutter/material.dart';

/// Ícones que a API pode referenciar pelo nome (menus e drawer), como pares
/// (normal, selecionado). Para disponibilizar um novo ícone, registre-o aqui
/// e na lista de ícones do app admin.
class AppIcons {
  static const byName = <String, (IconData, IconData)>{
    'home': (Icons.home_outlined, Icons.home),
    'pix': (Icons.pix_outlined, Icons.pix),
    'web': (Icons.public_outlined, Icons.public),
    'public': (Icons.public_outlined, Icons.public),
    'credit_card': (Icons.credit_card_outlined, Icons.credit_card),
    'menu': (Icons.menu, Icons.menu),
    'receipt_long': (Icons.receipt_long_outlined, Icons.receipt_long),
    'settings': (Icons.settings_outlined, Icons.settings),
    'logout': (Icons.logout, Icons.logout),
    'person': (Icons.person_outline, Icons.person),
    'help': (Icons.help_outline, Icons.help),
    'info': (Icons.info_outline, Icons.info),
    'notifications': (Icons.notifications_outlined, Icons.notifications),
    'savings': (Icons.savings_outlined, Icons.savings),
    'trending_up': (Icons.trending_up, Icons.trending_up),
    'qr_code': (Icons.qr_code, Icons.qr_code),
    'swap_horiz': (Icons.swap_horiz, Icons.swap_horiz),
    'account_balance': (Icons.account_balance_outlined, Icons.account_balance),
    'shield': (Icons.shield_outlined, Icons.shield),
    'star': (Icons.star_outline, Icons.star),
  };

  /// Usado quando a API envia um ícone desconhecido.
  static const fallback = (Icons.apps_outlined, Icons.apps);

  static (IconData, IconData) of(String? name) => byName[name] ?? fallback;
}
