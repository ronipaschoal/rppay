import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay/features/pix/presentation/views/pix_confirm_view.dart';
import 'package:rppay/features/pix/presentation/views/pix_transfer_view.dart';

import '../../../../helpers/fake_auth.dart';

void main() {
  Future<void> pump(WidgetTester tester, {int? availableCents}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withAuth(PixTransferPage(availableCents: availableCents)),
    );
  }

  Finder keyField() => find.byKey(const Key('pix-key-field'));
  Finder amountField() => find.widgetWithText(TextFormField, 'Valor');
  Future<void> tapContinue(WidgetTester tester) async {
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
  }

  testWidgets('valida chave e valor antes de continuar', (tester) async {
    await pump(tester, availableCents: 50000);

    await tapContinue(tester);
    expect(find.text('Informe a chave Pix'), findsOneWidget);
    expect(find.text('Informe um valor maior que zero'), findsOneWidget);

    await tester.enterText(keyField(), '529.982.247-24');
    await tester.enterText(amountField(), '50001');
    await tapContinue(tester);
    expect(find.text('CPF inválido'), findsOneWidget);
    expect(find.text('Saldo insuficiente'), findsOneWidget);
    expect(find.byType(PixConfirmPage), findsNothing);
  });

  testWidgets('mostra o saldo disponível ou o limite', (tester) async {
    await pump(tester, availableCents: 123456);
    expect(find.text(r'Saldo disponível: R$ 1.234,56'), findsOneWidget);
  });

  testWidgets('sem saldo conhecido, avisa o limite por Pix', (tester) async {
    await pump(tester);
    expect(find.text(r'Até R$ 10.000,00 por Pix'), findsOneWidget);
  });

  testWidgets('trocar o tipo de chave muda a validação', (tester) async {
    await pump(tester, availableCents: 50000);

    await tester.tap(find.text('E-mail'));
    await tester.pump();
    expect(find.text('Chave Pix (E-mail)'), findsOneWidget);

    await tester.enterText(keyField(), 'nao-e-email');
    await tapContinue(tester);
    expect(find.text('E-mail inválido'), findsOneWidget);

    await tester.tap(find.text('Celular'));
    await tester.pump();
    await tester.enterText(keyField(), '+55 (11) 3456-7890');
    await tapContinue(tester);
    expect(
      find.text('Celular inválido (use +55, DDD e o número)'),
      findsOneWidget,
    );
  });

  testWidgets('com tudo certo, vai para a confirmação com a senha', (
    tester,
  ) async {
    await pump(tester, availableCents: 50000);

    await tester.tap(find.text('Chave aleatória'));
    await tester.pump();
    await tester.enterText(keyField(), '123E4567-E89B-12D3-A456-426614174000');
    await tester.enterText(amountField(), '2500');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Descrição (opcional)'),
      '  Presente   de aniversário ',
    );
    await tapContinue(tester);

    expect(find.byType(PixConfirmPage), findsOneWidget);
    final page = tester.widget<PixConfirmPage>(find.byType(PixConfirmPage));
    expect(page.draft.amountCents, 2500);
    expect(page.draft.key, '123e4567-e89b-12d3-a456-426614174000');
    expect(page.draft.description, 'Presente de aniversário');
    expect(find.text(r'R$ 25,00'), findsOneWidget);
    expect(find.text('Chave Pix (Chave aleatória)'), findsOneWidget);
  });
}
