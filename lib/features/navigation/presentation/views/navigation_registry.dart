import 'package:flutter/material.dart';
import '../../../home/presentation/views/home_view.dart';
import '../../../pix/presentation/views/pix_view.dart';

/// Páginas nativas que a API pode referenciar pela `route` de um menu `page`
/// (ou de um item do drawer com ação `tab`). Para disponibilizar uma nova
/// página, basta registrá-la aqui. Os ícones ficam em `core/constants/
/// app_icons.dart`.
const navigationPages = <String, Widget>{'home': HomePage(), 'pix': PixPage()};
