import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/features/account/presentation/cubits/account_cubit.dart';
import 'package:rppay/features/account/presentation/views/deposit_view.dart';
import 'package:rppay/features/account/presentation/views/receipt_view.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_state.dart';

import '../../../../helpers/fake_account.dart';
import '../../../../helpers/fake_auth.dart';

void main() {
  late FakeAccountRepository account;
  late FakeAuthRepository authRepository;
  late AuthCubit auth;

  setUp(() {
    account = FakeAccountRepository(balance: 0);
    authRepository = FakeAuthRepository(stored: testSession());
    auth = AuthCubit(repository: authRepository)..signedIn(testUser);
  });

  /// Uma tela com o [AccountCubit] e um botão que abre o depósito, como a
  /// Home faz. As chamadas da API vão para [client].
  Future<void> pumpAndOpen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withAuth(
        BlocProvider(
          create: (_) => AccountCubit(repository: account),
          child: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => DepositPage.open(context),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
        repository: authRepository,
        cubit: auth,
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Finder amountField() => find.byType(TextFormField);
  Finder submit() => find.widgetWithText(ElevatedButton, 'Depositar');

  http.Response json(Object body, int status) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  testWidgets('valida o valor antes de chamar a API', (tester) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return json({}, 500);
    });
    await http.runWithClient(() async {
      await pumpAndOpen(tester);

      await tester.tap(submit());
      await tester.pump();
      expect(find.text('Informe um valor maior que zero'), findsOneWidget);

      await tester.enterText(amountField(), '1000001');
      expect(find.text('10.000,01'), findsOneWidget);
      await tester.tap(submit());
      await tester.pump();
      expect(
        find.text(r'O valor máximo por operação é R$ 10.000,00'),
        findsOneWidget,
      );
    }, () => client);
    expect(requests, isEmpty);
  });

  testWidgets('deposita, mostra o comprovante e atualiza o saldo', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return json({
        'id': 9,
        'type': 'deposit',
        'amountCents': 5000,
        'balanceAfterCents': 5000,
        'createdAt': '2026-12-27T15:30:00Z',
      }, 201);
    });
    await http.runWithClient(() async {
      await pumpAndOpen(tester);

      await tester.enterText(amountField(), '5000');
      expect(find.text('50,00'), findsOneWidget);
      await tester.tap(submit());
      await tester.pumpAndSettle();
    }, () => client);

    final request = requests.single;
    expect(request.url.path, '/account/deposits');
    expect(jsonDecode(request.body), {'amountCents': 5000});
    expect(request.headers['Idempotency-Key'], hasLength(36));

    expect(find.byType(ReceiptPage), findsOneWidget);
    expect(find.text('Depósito realizado'), findsOneWidget);
    expect(find.text(r'R$ 50,00'), findsWidgets);
    // Quem abriu o depósito já atualizou o saldo e o extrato.
    expect(account.transactionCalls, isNotEmpty);

    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget);
  });

  testWidgets('erro da API aparece na tela', (tester) async {
    final client = MockClient(
      (_) async => json({'error': 'Erro interno'}, 500),
    );
    await http.runWithClient(() async {
      await pumpAndOpen(tester);
      await tester.enterText(amountField(), '100');
      await tester.tap(submit());
      await tester.pumpAndSettle();
    }, () => client);

    expect(find.text('Erro interno'), findsOneWidget);
    expect(find.byType(ReceiptPage), findsNothing);
    expect(account.transactionCalls, isEmpty);
  });

  testWidgets('401 volta ao login com sessão expirada', (tester) async {
    final client = MockClient(
      (_) async => json({'error': 'Sessão expirada. Entre novamente.'}, 401),
    );
    await http.runWithClient(() async {
      await pumpAndOpen(tester);
      await tester.enterText(amountField(), '100');
      await tester.tap(submit());
      await tester.pumpAndSettle();
    }, () => client);

    expect(
      auth.state,
      const AuthUnauthenticatedState(message: AuthCubit.sessionExpiredMessage),
    );
    expect(authRepository.stored, isNull);
  });
}
