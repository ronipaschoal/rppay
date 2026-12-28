import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/auth/domain/entities/auth_failure.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_state.dart';
import 'package:rppay/features/auth/presentation/views/delete_account_view.dart';

import '../../../../helpers/fake_auth.dart';

void main() {
  late FakeAuthRepository repository;
  late AuthCubit auth;

  setUp(() {
    repository = FakeAuthRepository(stored: testSession());
    auth = AuthCubit(repository: repository)..signedIn(testUser);
  });

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withAuth(const DeleteAccountPage(), repository: repository, cubit: auth),
    );
  }

  Finder submit() => find.text('Excluir minha conta');

  Future<void> fillAndSubmit(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextFormField), password);
    await tester.pump();
    await tester.ensureVisible(submit());
    await tester.tap(submit());
    await tester.pumpAndSettle();
  }

  testWidgets('explica as consequências', (tester) async {
    await pumpPage(tester);

    expect(find.text('Excluir sua conta do RP Pay'), findsOneWidget);
    expect(find.textContaining('Não dá para desfazer'), findsOneWidget);
    expect(find.textContaining('extrato'), findsWidgets);
  });

  testWidgets('sem senha não chama a API', (tester) async {
    await pumpPage(tester);

    await tester.ensureVisible(submit());
    await tester.tap(submit());
    await tester.pump();

    expect(find.text('Informe sua senha para confirmar'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(repository.deleteCalls, isEmpty);
  });

  testWidgets('cancelar a confirmação não exclui', (tester) async {
    await pumpPage(tester);

    await fillAndSubmit(tester, 'senha-do-app-1');
    expect(find.text('Excluir conta definitivamente?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar').last);
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, isEmpty);
    expect(auth.state, isA<AuthAuthenticatedState>());
  });

  testWidgets('confirmar exclui a conta e sai com o aviso', (tester) async {
    await pumpPage(tester);

    await fillAndSubmit(tester, 'senha-do-app-1');
    await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, ['senha-do-app-1']);
    expect(
      auth.state,
      const AuthUnauthenticatedState(message: AuthCubit.accountDeletedMessage),
    );
  });

  testWidgets('senha errada aparece no campo e some ao digitar', (
    tester,
  ) async {
    repository.deleteError = const AuthFailure(
      AuthFailureType.wrongPassword,
      'Senha incorreta',
    );
    await pumpPage(tester);

    await fillAndSubmit(tester, 'errada');
    await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(find.text('Senha incorreta'), findsOneWidget);
    expect(auth.state, isA<AuthAuthenticatedState>());

    await tester.enterText(find.byType(TextFormField), 'outra');
    await tester.pump();
    expect(find.text('Senha incorreta'), findsNothing);
  });

  testWidgets('bloqueio aparece como erro geral', (tester) async {
    repository.deleteError = const AuthFailure(
      AuthFailureType.tooManyRequests,
      'Muitas tentativas de senha. Tente novamente em 15 minutos.',
    );
    await pumpPage(tester);

    await fillAndSubmit(tester, 'x');
    await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(
      find.text('Muitas tentativas de senha. Tente novamente em 15 minutos.'),
      findsOneWidget,
    );
  });

  testWidgets('401 encerra a sessão com o aviso de expirada', (tester) async {
    repository.deleteError = const AuthFailure(
      AuthFailureType.unauthorized,
      'Sessão expirada. Entre novamente.',
    );
    await pumpPage(tester);

    await fillAndSubmit(tester, 'x');
    await tester.tap(find.widgetWithText(TextButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(
      auth.state,
      const AuthUnauthenticatedState(message: AuthCubit.sessionExpiredMessage),
    );
  });
}
