import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abre [uri] fora do app (navegador). Se não conseguir, mostra um aviso.
Future<void> openExternalLink(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    messenger?.showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir o link')),
    );
  }
}
