import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/core/utils/date_format.dart';
import 'package:rppay/features/account/presentation/views/receipt_view.dart';

import '../../../../helpers/fake_account.dart';
import '../../../../helpers/fake_auth.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(withAuth(page));
  }

  testWidgets('comprovante do Pix mostra todos os dados', (tester) async {
    await pump(tester, ReceiptPage(transaction: testPix(id: 42)));

    expect(find.text('Comprovante'), findsOneWidget);
    expect(find.text('Pix (simulado) enviado'), findsOneWidget);
    expect(find.text(r'R$ 123,45'), findsOneWidget);
    expect(find.text('529.982.247-25'), findsOneWidget);
    expect(find.text('CPF'), findsOneWidget);
    expect(find.text('Almoço'), findsOneWidget);
    expect(find.text(DateFormatBr.dateTime(testDate)), findsOneWidget);
    expect(find.text(r'R$ 876,55'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('comprovante do depósito não tem chave', (tester) async {
    await pump(tester, ReceiptPage(transaction: testDeposit()));

    expect(find.text('Depósito realizado'), findsOneWidget);
    expect(find.text('Chave Pix'), findsNothing);
    expect(find.text('Tipo de chave'), findsNothing);
    expect(find.text('Saldo após'), findsOneWidget);
  });

  testWidgets('Concluir fecha o comprovante', (tester) async {
    await pump(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ReceiptPage(transaction: testDeposit()),
            ),
          ),
          child: const Text('abrir'),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();

    expect(find.byType(ReceiptPage), findsNothing);
    expect(find.text('abrir'), findsOneWidget);
  });
}
