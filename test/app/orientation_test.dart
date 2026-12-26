import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/app/orientation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('lockPortrait', () {
    final calls = <MethodCall>[];

    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            calls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    test('pede ao sistema só a orientação retrato', () async {
      await lockPortrait();

      final orientationCalls = calls.where(
        (call) => call.method == 'SystemChrome.setPreferredOrientations',
      );
      expect(orientationCalls, hasLength(1));
      expect(orientationCalls.single.arguments, [
        'DeviceOrientation.portraitUp',
      ]);
    });
  });

  group('configuração nativa', () {
    test('o AndroidManifest trava a activity em retrato', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();

      expect(manifest, contains('android:screenOrientation="portrait"'));
    });

    test('o Info.plist do iOS só lista retrato', () {
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      final orientations = RegExp(
        r'UIInterfaceOrientation\w+',
      ).allMatches(plist).map((match) => match.group(0)).toSet();

      expect(orientations, {'UIInterfaceOrientationPortrait'});
    });
  });
}
