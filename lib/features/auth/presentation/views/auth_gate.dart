import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../navigation/presentation/views/main_navigation_view.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/auth_state.dart';
import 'login_view.dart';

/// Primeira tela depois da Splash: mostra o login ou a navegação principal,
/// conforme a sessão no [AuthCubit] (fornecido pelo `App`).
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      // Só quando entra ou sai (o usuário atualizado pela API não conta).
      listenWhen: (previous, current) =>
          previous.runtimeType != current.runtimeType,
      listener: (context, state) {
        // Fecha o que estiver por cima (cadastro, webviews, páginas abertas
        // pelo drawer): a tela da vez é a deste gate.
        Navigator.of(context).popUntil((route) => route.isFirst);
        if (state is AuthUnauthenticatedState && state.message != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      builder: (context, state) => switch (state) {
        AuthAuthenticatedState(:final user) => MainNavigationPage(
          // Usuário diferente (outra conta ou nome atualizado pela API):
          // página nova, com os menus refeitos para os dados dele.
          key: ValueKey(user),
          user: user,
        ),
        AuthUnauthenticatedState() => const LoginPage(),
        _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
      },
    );
  }
}
