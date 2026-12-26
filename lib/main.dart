import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rppay/app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // O app só funciona em retrato (Android/iOS; na web não tem efeito).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const App());
}
