import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Guarda no aparelho as últimas respostas da API (listas de objetos JSON),
/// para o app abrir sem internet. Falhas de leitura/escrita nunca sobem: o
/// cache é só um extra, a API continua sendo a fonte da verdade.
class LocalCache {
  static const _prefix = 'cache:';

  /// Separa caches de origens diferentes (ex.: `prod:` para os itens de
  /// produção vistos no build dev): a chave fica `cache:<namespace><key>`.
  final String namespace;

  const LocalCache({this.namespace = ''});

  /// Lista salva em [key]; `null` se não houver ou estiver corrompida.
  Future<List<Map<String, dynamic>>?> readList(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefix$namespace$key');
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return null;
    }
  }

  /// Salva [value] em [key], substituindo o anterior.
  Future<void> writeList(String key, List<Map<String, dynamic>> value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefix$namespace$key', jsonEncode(value));
    } catch (_) {
      // Sem cache o app só não abre offline; não é motivo para falhar.
    }
  }
}
