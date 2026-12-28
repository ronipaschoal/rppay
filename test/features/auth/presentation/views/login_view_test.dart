import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/constants/legal_links.dart';
import 'package:rppay/core/widgets/demo_notice.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_state.dart';
import 'package:rppay/features/auth/presentation/views/login_view.dart';
import 'package:rppay/features/auth/presentation/views/register_view.dart';

import '../../../../helpers/fake_auth.dart';
import '../../../../helpers/fake_url_launcher.dart';

void main() {
  late FakeAuthRepository repository;
  late AuthCubit auth;

  setUp(() {
    repository = FakeAuthRepository();
    auth = AuthCubit(repository: repository);
  });

  Future<void> pumpLogin(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withAuth(const LoginPage(), repository: repository, cubit: auth),
    );
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder submit() => find.byType(ElevatedButton);

  Future<void> fillAndSubmit(WidgetTester tester) async {
    await tester.enterText(field('E-mail'), 'roni@example.com');
    await tester.enterText(field('Senha'), 'segredo-123');
    await tester.tap(submit());
    await tester.pump();
  }

  group('LoginPage', () {
    testWidgets('mostra o aviso de demonstração e abre a política', (
      tester,
    ) async {
      final launcher = FakeUrlLauncher.install();
      await pumpLogin(tester);

      expect(find.text(DemoNotice.defaultMessage), findsOneWidget);
      await tester.ensureVisible(find.text('Política de privacidade'));
      await tester.tap(find.text('Política de privacidade'));
      await tester.pump();

      expect(launcher.launched, [LegalLinks.privacyPolicy.toString()]);
    });

    testWidgets('valida os campos antes de chamar a API', (tester) async {
      await pumpLogin(tester);

      await tester.tap(submit());
      await tester.pump();
      expect(find.text('Informe seu e-mail'), findsOneWidget);
      expect(find.text('Informe sua senha'), findsOneWidget);

      await tester.enterText(field('E-mail'), 'roni@');
      await tester.tap(submit());
      await tester.pump();
      expect(find.text('Informe um e-mail válido'), findsOneWidget);

      expect(repository.loginCalls, isEmpty);
    });

    testWidgets('mostra o carregamento e entra no app', (tester) async {
      repository.pending = Completer();
      await pumpLogin(tester);

      await fillAndSubmit(tester);
      expect(
        find.descendant(
          of: submit(),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(tester.widget<ElevatedButton>(submit()).onPressed, isNull);

      repository.pending!.complete();
      await tester.pump();

      expect(repository.loginCalls, [('roni@example.com', 'segredo-123')]);
      expect(auth.state, const AuthAuthenticatedState(testUser));
    });

    for (final message in [
      'E-mail ou senha inválidos',
      'Muitas tentativas. Tente novamente mais tarde.',
      'Sem conexão com o servidor',
    ]) {
      testWidgets('mostra o erro "$message"', (tester) async {
        repository.loginError = AuthFailure(AuthFailureType.server, message);
        await pumpLogin(tester);

        await fillAndSubmit(tester);
        await tester.pump();

        expect(find.text(message), findsOneWidget);
        expect(auth.state, isNot(isA<AuthAuthenticatedState>()));
        // O botão volta a funcionar para tentar de novo.
        expect(tester.widget<ElevatedButton>(submit()).onPressed, isNotNull);
      });
    }

    testWidgets('mostra e esconde a senha', (tester) async {
      await pumpLogin(tester);
      bool obscured() => tester
          .widget<EditableText>(
            find.descendant(
              of: field('Senha'),
              matching: find.byType(EditableText),
            ),
          )
          .obscureText;

      expect(obscured(), isTrue);
      await tester.tap(find.byTooltip('Mostrar senha'));
      await tester.pump();
      expect(obscured(), isFalse);
      await tester.tap(find.byTooltip('Esconder senha'));
      await tester.pump();
      expect(obscured(), isTrue);
    });

    testWidgets('vai ao cadastro e volta', (tester) async {
      await pumpLogin(tester);

      await tester.tap(find.text('Não tem conta? Cadastre-se'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);

      await tester.tap(find.text('Já tem conta? Entrar'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}
