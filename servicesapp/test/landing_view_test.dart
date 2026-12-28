import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicesapp/core/constants/enums.dart';
import 'package:servicesapp/features/landing/domain/landing_content.dart';
import 'package:servicesapp/features/landing/presentation/landing_view.dart';

/// Página de entrada pública (`/`), que substituiu o onboarding a
/// 2026-12-28.
final _page = find.byType(Scrollable).first;

void main() {
  Future<Map<String, int>> pump(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <String, int>{};
    void hit(String name) => calls[name] = (calls[name] ?? 0) + 1;
    await tester.pumpWidget(
      MaterialApp(
        home: LandingView(
          data: const LandingViewData(
            whatsApp: '961 651 756',
            email: 'suporte@projardim.pt',
            responseTime: 'Respondemos em 1 dia útil',
            year: 2026,
          ),
          onLogin: () => hit('login'),
          onSignup: () => hit('signup'),
          onWhatsApp: () => hit('whatsapp'),
          onEmail: () => hit('email'),
          onTerms: () => hit('terms'),
          onPrivacy: () => hit('privacy'),
          onComplaintsBook: () => hit('complaints'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return calls;
  }

  testWidgets('telemóvel: entrar e criar conta a partir do topo',
      (tester) async {
    final calls = await pump(tester, const Size(390, 844));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Entrar'));
    await tester.tap(find.text('Pedir propostas'));
    await tester.tap(find.text('Sou Profissional'));
    expect(calls['login'], 1);
    expect(calls['signup'], 2);
    // No telemóvel não há atalhos para as secções no topo.
    expect(find.widgetWithText(TextButton, 'Planos'), findsNothing);
  });

  testWidgets('PC: atalhos no topo e sem overflow', (tester) async {
    await pump(tester, const Size(1440, 900));
    expect(tester.takeException(), isNull);
    expect(find.widgetWithText(TextButton, 'Planos'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Criar conta'), findsWidgets);
  });

  testWidgets('como funciona troca entre clientes e Profissionais',
      (tester) async {
    await pump(tester, const Size(390, 844));
    final first = LandingContent.clientSteps.first.title;
    final worker = LandingContent.workerSteps.first.title;
    await tester.scrollUntilVisible(find.text(first), 300, scrollable: _page);
    expect(find.text(worker), findsNothing);

    await tester.ensureVisible(find.text('Para Profissionais'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Para Profissionais'));
    await tester.pumpAndSettle();
    expect(find.text(worker), findsOneWidget);
    expect(find.text(first), findsNothing);
  });

  testWidgets('contactos e rodapé chamam os callbacks', (tester) async {
    final calls = await pump(tester, const Size(390, 844));
    for (final label in [
      'Falar por WhatsApp',
      'Escrever email',
      'Termos de utilização',
      'Política de Privacidade',
      'Livro de Reclamações',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        300,
        scrollable: _page,
      );
      await tester.tap(find.text(label));
    }
    expect(calls['whatsapp'], 1);
    expect(calls['email'], 1);
    expect(calls['terms'], 1);
    expect(calls['privacy'], 1);
    expect(calls['complaints'], 1);
  });

  test('planos vêm da mesma tabela da folha "Plano"', () {
    final free = LandingContent.plans
        .firstWhere((p) => p.tier == WorkerPlanTier.free)
        .features;
    final pro = LandingContent.plans
        .firstWhere((p) => p.tier == WorkerPlanTier.pro)
        .features;
    expect(free, contains('Trabalhos aceites: 5/mês'));
    expect(free, isNot(contains('Painel de ganhos')));
    expect(pro, contains('Trabalhos aceites: Sem limite'));
    expect(pro, contains('Painel de ganhos'));
  });

  test('textos em tom formal, sem "tu" nem "Jardineiro"', () {
    final all = [
      LandingContent.heroTitleLead,
      LandingContent.heroBody,
      LandingContent.workersBody,
      LandingContent.foundersBody,
      for (final s in LandingContent.clientSteps) ...[s.title, s.body],
      for (final s in LandingContent.workerSteps) ...[s.title, s.body],
      for (final f in LandingContent.faq) ...[f.question, f.answer],
    ].join(' ');
    for (final word in ['Encontra ', ' tu ', ' teu', ' tua', 'ardineiro']) {
      expect(all.contains(word), isFalse, reason: word);
    }
  });
}
