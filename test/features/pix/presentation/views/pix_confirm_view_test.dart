import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rppay/features/account/domain/entities/account_transaction_entity.dart';
import 'package:rppay/features/account/domain/entities/pix_key_type.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:rppay/features/auth/presentation/cubits/auth_state.dart';
import 'package:rppay/features/pix/domain/entities/pix_payment_draft_entity.dart';
import 'package:rppay/features/pix/presentation/views/pix_confirm_view.dart';

import '../../../../helpers/fake_auth.dart';

const _draft = PixPaymentDraftEntity(
  amountCents: 12345,
  key: '+5511987654321',
  keyType: PixKeyType.phone,
  description: 'Almoço',
);

http.Response _json(Object body, int status) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  late FakeAuthRepository authRepository;
  late AuthCubit auth;
  AccountTransactionEntity? result;

  setUp(() {
    authRepository = FakeAuthRepository(stored: testSession());
    auth = AuthCubit(repository: authRepository)..signedIn(testUser);
    result = null;
  });

  /// Abre a confirmação por cima de uma tela que guarda o resultado.
  Future<void> pumpAndOpen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withAuth(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context)
                  .push<AccountTransactionEntity>(
                    MaterialPageRoute(
                      builder: (_) => const PixConfirmPage(draft: _draft),
                    ),
                  );
            },
            child: const Text('abrir'),
          ),
        ),
        repository: authRepository,
        cubit: auth,
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  Finder password() => find.widgetWithText(TextFormField, 'Senha da conta');
  Future<void> confirm(WidgetTester tester, String value) async {
    await tester.enterText(password(), value);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Confirmar Pix'));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra o resumo do Pix', (tester) async {
    await pumpAndOpen(tester);

    expect(find.text(r'R$ 123,45'), findsOneWidget);
    expect(find.text('+55 (11) 98765-4321'), findsOneWidget);
    expect(find.text('Chave Pix (Celular)'), findsOneWidget);
    expect(find.text('Almoço'), findsOneWidget);
  });

  testWidgets('sem senha não chama a API', (tester) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return _json({}, 500);
    });
    await http.runWithClient(() async {
      await pumpAndOpen(tester);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirmar Pix'));
      await tester.pump();
    }, () => client);

    expect(find.text('Informe sua senha para confirmar'), findsOneWidget);
    expect(requests, isEmpty);
  });

  testWidgets('senha errada aparece no campo e some ao digitar', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => _json({'error': 'Senha incorreta'}, 403),
    );
    await http.runWithClient(() async {
      await pumpAndOpen(tester);
      await confirm(tester, 'errada');
      expect(find.text('Senha incorreta'), findsOneWidget);
      // Continua na tela e na sessão.
      expect(find.byType(PixConfirmPage), findsOneWidget);
      expect(auth.state, isA<AuthAuthenticatedState>());

      await tester.enterText(password(), 'outra');
      await tester.pump();
      expect(find.text('Senha incorreta'), findsNothing);
    }, () => client);
  });

  testWidgets('bloqueio e saldo insuficiente aparecem como aviso', (
    tester,
  ) async {
    var status = 429;
    final client = MockClient(
      (_) async => _json({
        'error': status == 429
            ? 'Muitas tentativas de senha. Tente novamente em 15 minutos.'
            : 'Saldo insuficiente',
      }, status),
    );
    await http.runWithClient(() async {
      await pumpAndOpen(tester);
      await confirm(tester, 'x');
      expect(
        find.text('Muitas tentativas de senha. Tente novamente em 15 minutos.'),
        findsOneWidget,
      );

      status = 422;
      await confirm(tester, 'y');
      expect(find.text('Saldo insuficiente'), findsOneWidget);
    }, () => client);
  });

  testWidgets('enviado, fecha devolvendo a transação', (tester) async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return _json({
        'id': 5,
        'type': 'pix_out',
        'amountCents': 12345,
        'balanceAfterCents': 0,
        'pixKey': '+5511987654321',
        'pixKeyType': 'phone',
        'description': 'Almoço',
        'createdAt': '2026-12-27T15:30:00Z',
      }, 201);
    });
    await http.runWithClient(() async {
      await pumpAndOpen(tester);
      await confirm(tester, 'senha-certa-1');
    }, () => client);

    expect(jsonDecode(sent.body), {
      'amountCents': 12345,
      'key': '+5511987654321',
      'keyType': 'phone',
      'description': 'Almoço',
      'password': 'senha-certa-1',
    });
    expect(sent.headers['Idempotency-Key'], hasLength(36));
    expect(find.byType(PixConfirmPage), findsNothing);
    expect(result?.id, 5);
  });

  testWidgets('401 volta ao login com sessão expirada', (tester) async {
    final client = MockClient(
      (_) async => _json({'error': 'Sessão expirada. Entre novamente.'}, 401),
    );
    await http.runWithClient(() async {
      await pumpAndOpen(tester);
      await confirm(tester, 'x');
    }, () => client);

    expect(
      auth.state,
      const AuthUnauthenticatedState(message: AuthCubit.sessionExpiredMessage),
    );
  });
}
