import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

/// Pergunta se o usuário quer mesmo sair da conta. Retorna `true` só se ele
/// confirmar.
Future<bool> showLogoutDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    // No web, uma webview (<iframe>) por baixo roubaria os cliques do
    // diálogo; o PointerInterceptor devolve os cliques ao Flutter.
    builder: (context) => PointerInterceptor(
      child: AlertDialog(
        title: const Text('Sair da conta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    ),
  );
  return confirmed ?? false;
}
