import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

/// Registra as urls abertas fora do app, sem abrir nada de verdade. Use
/// [install] no `setUp`.
class FakeUrlLauncher extends Fake
    with MockPlatformInterfaceMixin
    implements UrlLauncherPlatform {
  final launched = <String>[];
  bool opens = true;

  static FakeUrlLauncher install() {
    final launcher = FakeUrlLauncher();
    UrlLauncherPlatform.instance = launcher;
    return launcher;
  }

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    return opens;
  }
}
