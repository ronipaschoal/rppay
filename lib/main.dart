import 'package:flutter/material.dart';
import 'package:rppay/app/app.dart';
import 'package:rppay/app/orientation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await lockPortrait();
  runApp(const App());
}
