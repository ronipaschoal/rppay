import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/environment/build_environment.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/device_frame.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/presentation/cubits/auth_cubit.dart';
import '../features/items_source/data/repositories/items_source_repository_impl.dart';
import '../features/items_source/domain/repositories/items_source_repository.dart';
import '../features/items_source/presentation/cubits/items_source_cubit.dart';
import '../features/items_source/presentation/views/items_source_ribbon.dart';
import '../features/splash/presentation/views/splash_view.dart';

class App extends StatelessWidget {
  /// Repositório de contas; os testes passam um falso.
  final AuthRepository? authRepository;

  /// Liga as ferramentas do build dev (selo da origem dos itens); `null` usa
  /// [BuildEnvironment.devToolsEnabled]. Os testes passam `true`/`false`.
  final bool? devTools;

  /// Repositório da origem dos itens (só com [devTools]); os testes passam
  /// um falso.
  final ItemsSourceRepository? itemsSourceRepository;

  const App({
    super.key,
    this.authRepository,
    this.devTools,
    this.itemsSourceRepository,
  });

  /// Navigator do app, para o selo (que fica acima dele) abrir a folha.
  static final _devNavigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final devTools = this.devTools ?? BuildEnvironment.devToolsEnabled;
    Widget app = MaterialApp(
      title: 'RPPay',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      navigatorKey: devTools ? _devNavigatorKey : null,
      builder: (context, child) => DeviceFrame(
        child: devTools
            ? ItemsSourceRibbon(navigatorKey: _devNavigatorKey, child: child!)
            : child!,
      ),
      home: const SplashPage(),
    );
    if (devTools) {
      // Só no build dev: de onde vêm os menus e o drawer (selo no canto).
      app = RepositoryProvider<ItemsSourceRepository>(
        create: (_) => itemsSourceRepository ?? ItemsSourceRepositoryImpl(),
        child: BlocProvider(
          create: (context) => ItemsSourceCubit(
            repository: context.read<ItemsSourceRepository>(),
          )..load(),
          child: app,
        ),
      );
    }

    // A sessão vale para o app inteiro (login, cadastro e navegação), por
    // isso o repositório e o AuthCubit ficam acima do MaterialApp. O cubit é
    // criado (e lê a sessão salva) só quando o AuthGate aparece, depois da
    // Splash: assim o gate já está ouvindo e mostra o aviso de sessão
    // expirada.
    return RepositoryProvider<AuthRepository>(
      create: (_) => authRepository ?? AuthRepositoryImpl(),
      child: BlocProvider(
        create: (context) =>
            AuthCubit(repository: context.read<AuthRepository>())
              ..checkSession(),
        child: app,
      ),
    );
  }
}
