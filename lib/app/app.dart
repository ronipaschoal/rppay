import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/device_frame.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/presentation/cubits/auth_cubit.dart';
import '../features/splash/presentation/views/splash_view.dart';

class App extends StatelessWidget {
  /// Repositório de contas; os testes passam um falso.
  final AuthRepository? authRepository;

  const App({super.key, this.authRepository});

  @override
  Widget build(BuildContext context) {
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
        child: MaterialApp(
          title: 'RPPay',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          builder: (context, child) => DeviceFrame(child: child!),
          home: const SplashPage(),
        ),
      ),
    );
  }
}
