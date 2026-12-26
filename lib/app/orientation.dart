import 'package:flutter/services.dart';

/// Trava o app em retrato (Android/iOS; na web não tem efeito).
///
/// O manifesto do Android e o Info.plist do iOS também só declaram retrato;
/// esta chamada garante a trava em tempo de execução.
Future<void> lockPortrait() =>
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
