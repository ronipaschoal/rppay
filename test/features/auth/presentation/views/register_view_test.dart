import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/widgets/demo_notice.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_state.dart';
import 'package:rppay/features/auth/presentation/views/register_view.dart';

import '../../../../helpers/fake_auth.dart';

const _emailTaken = 'Já existe uma conta com este e-mail';

void main() {
  late FakeAuthRepository repository;
  late AuthCubit auth;

  setUp(() {
    repository = FakeAuthRepository();
    auth = AuthCubit(repository: repository);
  });

  Future<void> pumpRegister(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withAuth(const RegisterPage(), repository: repository, cubit: auth),
    );
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Finder submit() => find.byType(ElevatedButton);

  Future<void> tapSubmit(WidgetTester tester) async {
    await tester.ensureVisible(submit());
    await tester.tap(submit());
    await tester.pump();
  }

  Future<void> fill(
    WidgetTester tester, {
    String name = 'Roni Paschoal',
    String email = 'roni@example.com',
    String password = 'segredo-123',
    String? confirmation,
  }) async {
    await tester.enterText(field('Nome'), name);
    await tester.enterText(field('E-mail'), email);
    await tester.enterText(field('Senha'), password);
    await tester.enterText(field('Confirmar senha'), confirmation ?? password);
  }

  group('RegisterPage', () {
    testWidgets('mostra o aviso de demonstração e o link da política', (
      tester,
    ) async {
      await pumpRegister(tester);

      expect(find.text(DemoNotice.defaultMessage), findsOneWidget);
      expect(find.text('Política de privacidade'), findsOneWidget);
    });

    testWidgets('campos vazios mostram o que falta', (tester) async {
      await pumpRegister(tester);

      await tapSubmit(tester);

      expect(find.text('Informe seu nome'), findsOneWidget);
      expect(find.text('Informe seu e-mail'), findsOneWidget);
      expect(find.text('Informe uma senha'), findsOneWidget);
      expect(find.text('Confirme a senha'), findsOneWidget);
      expect(repository.registerCalls, isEmpty);
    });

    testWidgets('valida nome, e-mail, tamanho da senha e confirmação', (
      tester,
    ) async {
      await pumpRegister(tester);

      await fill(
        tester,
        name: 'R',
        email: 'roni@exemplo',
        password: 'curta',
        confirmation: 'outra',
      );
      await tapSubmit(tester);

      expect(
        find.text('Informe um nome de 2 a 100 caracteres'),
        findsOneWidget,
      );
      expect(find.text('Informe um e-mail válido'), findsOneWidget);
      expect(
        find.text('A senha deve ter ao menos 10 caracteres'),
        findsOneWidget,
      );
      expect(find.text('As senhas não conferem'), findsOneWidget);

      await fill(tester, password: 'x' * 73);
      await tapSubmit(tester);
      expect(
        find.text('A senha deve ter no máximo 72 caracteres'),
        findsOneWidget,
      );
      expect(repository.registerCalls, isEmpty);
    });

    testWidgets('mostra o carregamento e entra com a conta criada', (
      tester,
    ) async {
      repository.pending = Completer();
      await pumpRegister(tester);

      await fill(tester);
      await tapSubmit(tester);
      expect(
        find.descendant(
          of: submit(),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      repository.pending!.complete();
      await tester.pump();

      expect(repository.registerCalls, [
        ('Roni Paschoal', 'roni@example.com', 'segredo-123'),
      ]);
      expect(auth.state, const AuthAuthenticatedState(testUser));
    });

    testWidgets('erro 409 aparece no campo e-mail e some ao editar', (
      tester,
    ) async {
      repository.registerError = const AuthFailure(
        AuthFailureType.emailTaken,
        _emailTaken,
        fields: {'email': _emailTaken},
      );
      await pumpRegister(tester);

      await fill(tester);
      await tapSubmit(tester);
      await tester.pump();

      expect(
        find.descendant(of: field('E-mail'), matching: find.text(_emailTaken)),
        findsOneWidget,
      );
      // Sem banner repetindo a mensagem.
      expect(find.text(_emailTaken), findsOneWidget);

      await tester.enterText(field('E-mail'), 'outro@example.com');
      await tester.pump();
      expect(find.text(_emailTaken), findsNothing);
    });

    testWidgets('erros 422 aparecem embaixo de cada campo', (tester) async {
      repository.registerError = const AuthFailure(
        AuthFailureType.invalidInput,
        'Dados inválidos',
        fields: {'name': 'Nome recusado', 'password': 'Senha recusada'},
      );
      await pumpRegister(tester);

      await fill(tester);
      await tapSubmit(tester);
      await tester.pump();

      expect(
        find.descendant(
          of: field('Nome'),
          matching: find.text('Nome recusado'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: field('Senha'),
          matching: find.text('Senha recusada'),
        ),
        findsOneWidget,
      );
      expect(find.text('Dados inválidos'), findsNothing);
    });

    testWidgets('429 mostra a mensagem geral', (tester) async {
      const message = 'Muitas tentativas. Tente novamente mais tarde.';
      repository.registerError = const AuthFailure(
        AuthFailureType.tooManyRequests,
        message,
      );
      await pumpRegister(tester);

      await fill(tester);
      await tapSubmit(tester);
      await tester.pump();

      expect(find.text(message), findsOneWidget);
      expect(auth.state, isNot(isA<AuthAuthenticatedState>()));
    });
  });
}
