import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:rppay/features/account/data/repositories/account_repository_impl.dart';
import 'package:rppay/features/account/presentation/cubits/account_cubit.dart';
import 'package:rppay/features/account/presentation/views/receipt_view.dart';
import 'package:rppay/features/auth/domain/repositories/auth_repository.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_state.dart';
import 'package:rppay/features/home/presentation/views/home_view.dart';
import 'package:rppay/features/home/presentation/views/widgets/balance_card.dart';

import '../../../../helpers/fake_account.dart';
import '../../../../helpers/fake_auth.dart';

/// A Home com o `AccountCubit` e o `AccountRepositoryImpl` de verdade, que
/// falam com a [FakeAccountApi] (como a `MainNavigationPage` monta).
void main() {
  late FakeAccountApi api;
  late FakeAuthRepository authRepository;
  late AuthCubit auth;

  setUp(() {
    api = FakeAccountApi();
    authRepository = FakeAuthRepository(stored: testSession());
    auth = AuthCubit(repository: authRepository)..signedIn(testUser);
  });

  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withAuth(
        BlocProvider(
          create: (context) => AccountCubit(
            repository: AccountRepositoryImpl(
              auth: context.read<AuthRepository>(),
            ),
          )..load(),
          child: const HomePage(),
        ),
        repository: authRepository,
        cubit: auth,
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder balance(String text) =>
      find.descendant(of: find.byType(BalanceCard), matching: find.text(text));

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).last,
      );

  testWidgets('mostra o saldo real e o extrato vazio de uma conta nova', (
    tester,
  ) async {
    await http.runWithClient(() => pumpHome(tester), () => api.client);

    expect(balance(r'R$ 0,00'), findsOneWidget);
    expect(find.text('12.450,80'), findsNothing);
    await scrollTo(tester, find.text('Nenhuma transação ainda'));
    expect(find.text('Nenhuma transação ainda'), findsOneWidget);
  });

  testWidgets('o olho esconde e mostra o saldo', (tester) async {
    api.balance = 123456;
    await http.runWithClient(() => pumpHome(tester), () => api.client);

    expect(balance(r'R$ 1.234,56'), findsOneWidget);
    await tester.tap(find.byTooltip('Esconder saldo'));
    await tester.pump();
    expect(balance(r'R$ 1.234,56'), findsNothing);
    expect(balance(r'R$ ••••••'), findsOneWidget);
    await tester.tap(find.byTooltip('Mostrar saldo'));
    await tester.pump();
    expect(balance(r'R$ 1.234,56'), findsOneWidget);
  });

  testWidgets('depositar pela ação rápida atualiza saldo e extrato', (
    tester,
  ) async {
    await http.runWithClient(() async {
      await pumpHome(tester);

      await tester.tap(find.text('Depositar'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '150000');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Depositar'));
      await tester.pumpAndSettle();

      expect(find.text('Depósito realizado'), findsOneWidget);
      await tester.ensureVisible(find.text('Concluir'));
      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
    }, () => api.client);

    expect(balance(r'R$ 1.500,00'), findsOneWidget);
    await scrollTo(tester, find.text(r'+ R$ 1.500,00'));
    expect(find.text('Depósito'), findsOneWidget);
  });

  testWidgets('Pix: chave, valor, senha errada, senha certa, comprovante', (
    tester,
  ) async {
    api.balance = 100000;
    await http.runWithClient(() async {
      await pumpHome(tester);

      await tester.tap(find.text('Pix (simulado)'));
      await tester.pumpAndSettle();
      expect(find.text(r'Saldo disponível: R$ 1.000,00'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('pix-key-field')),
        '529.982.247-25',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Valor'),
        '12345',
      );
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha da conta'),
        'errada',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirmar Pix'));
      await tester.pumpAndSettle();
      expect(find.text('Senha incorreta'), findsOneWidget);
      expect(api.balance, 100000);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Senha da conta'),
        api.password,
      );
      // Um quadro para o erro de senha sair do campo.
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirmar Pix'));
      await tester.pumpAndSettle();
      expect(find.byType(ReceiptPage), findsOneWidget);
      expect(find.text('Pix (simulado) enviado'), findsOneWidget);
      expect(find.text('529.982.247-25'), findsOneWidget);
      expect(find.text(r'R$ 876,55'), findsOneWidget);
      await tester.ensureVisible(find.text('Concluir'));
      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
    }, () => api.client);

    // Cada tentativa levou uma Idempotency-Key própria.
    final pixRequests = api.requests.where(
      (r) => r.url.path == '/pix/payments',
    );
    expect(
      pixRequests.map((r) => r.headers['Idempotency-Key']).toSet(),
      hasLength(2),
    );
    expect(balance(r'R$ 876,55'), findsOneWidget);
    await scrollTo(tester, find.text(r'- R$ 123,45'));
    expect(find.text('Pix (simulado) enviado'), findsOneWidget);
  });

  testWidgets('tocar num item do extrato abre o comprovante', (tester) async {
    api.balance = 0;
    api.transactions.add({
      'id': 77,
      'type': 'pix_out',
      'amountCents': 5000,
      'balanceAfterCents': 0,
      'pixKey': 'ana@example.com',
      'pixKeyType': 'email',
      'description': 'Cinema',
      'createdAt': '2026-12-27T15:30:00Z',
    });
    await http.runWithClient(() async {
      await pumpHome(tester);
      await scrollTo(tester, find.textContaining('Cinema'));
      // Inteiro na tela (o scroll para assim que o item aparece).
      await tester.ensureVisible(find.textContaining('Cinema'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Cinema'));
      await tester.pumpAndSettle();
    }, () => api.client);

    expect(find.byType(ReceiptPage), findsOneWidget);
    expect(find.text('ana@example.com'), findsOneWidget);
    expect(find.text('E-mail'), findsOneWidget);
    expect(find.text('77'), findsOneWidget);
  });

  testWidgets('sem internet mostra o erro e tenta de novo', (tester) async {
    api.offline = true;
    await http.runWithClient(() async {
      await pumpHome(tester);
      expect(find.text('Sem conexão com o servidor'), findsOneWidget);

      api.offline = false;
      await tester.tap(find.text('Tentar Novamente'));
      await tester.pumpAndSettle();
    }, () => api.client);

    expect(balance(r'R$ 0,00'), findsOneWidget);
  });

  testWidgets('401 da API volta ao login com sessão expirada', (tester) async {
    api.forceStatus = 401;
    await http.runWithClient(() => pumpHome(tester), () => api.client);

    expect(
      auth.state,
      const AuthUnauthenticatedState(message: AuthCubit.sessionExpiredMessage),
    );
  });
}
