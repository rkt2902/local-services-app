import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servicesapp/core/widgets/primary_action_button.dart';
import 'package:servicesapp/features/admin/application/admin_labels.dart';
import 'package:servicesapp/features/admin/application/admin_providers.dart';
import 'package:servicesapp/features/admin/data/admin_inbox_models.dart';
import 'package:servicesapp/features/admin/data/admin_invite_models.dart';
import 'package:servicesapp/features/admin/data/admin_repository.dart';
import 'package:servicesapp/features/admin/presentation/admin_inbox_page.dart';
import 'package:servicesapp/features/admin/presentation/admin_shell.dart';

// Caixa de entrada do painel (0086). As RPCs (entrada, recusas, respostas
// ligadas ao caso, limpeza) são testadas na BD
// (supabase/tests/audit/98_admin_inbox.sql).

Map<String, dynamic> _messageJson({String? caseId, List replies = const []}) =>
    {
      'id': 'm1',
      'from_email': 'ana@example.com',
      'from_name': 'Ana Silva',
      'subject': 'Dúvida sobre o pedido',
      'body_text': 'Bom dia.\nO Profissional não apareceu.',
      'received_at': '2026-11-28T10:30:00Z',
      'case_id': caseId,
      'case_number': caseId == null ? null : 12,
      'case_status': caseId == null ? null : 'open',
      'person_id': 'p1',
      'person_name': 'Ana Silva',
      'person_role': 'client',
      'invited': false,
      'opted_out': false,
      'earlier_count': 2,
      'attachments': [
        {'filename': 'foto.jpg', 'size': 1200},
      ],
      'replies': replies,
    };

class _FakeRepo implements AdminRepository {
  final replies = <(String, String)>[];
  AdminInviteException? replyError;

  @override
  Future<void> sendInboxReply(String id, String text) async {
    if (replyError != null) throw replyError!;
    replies.add((id, text));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('modelos', () {
    test('ficha de um email', () {
      final m = AdminInboxMessage.fromJson(
        _messageJson(
          caseId: 'c1',
          replies: [
            {
              'id': 'r1',
              'body_text': 'Olá',
              'status': 'sent',
              'sent_at': '2026-11-28T11:00:00Z',
            },
          ],
        ),
      );
      expect(m.senderLabel, 'Ana Silva');
      expect(m.person?.roleLabel, 'Cliente');
      expect(m.person?.adminRoute, '/admin/clientes/p1');
      expect(m.caseNumber, 12);
      expect(m.attachments.single.filename, 'foto.jpg');
      expect(m.replies.single.status, AdminInviteStatus.sent);
      expect(m.earlierCount, 2);
    });

    test('linha da lista: Profissional, sem nome usa o email', () {
      final item = AdminInboxItem.fromJson({
        'id': 'm2',
        'from_email': 'rui@example.com',
        'subject': 'Re: Convite',
        'snippet': 'Sim, quero',
        'person_id': 'w1',
        'person_role': 'worker',
        'invited': true,
        'attachments': 0,
        'unread_count': 3,
      });
      expect(item.senderLabel, 'rui@example.com');
      expect(item.unread, isTrue);
      expect(item.person?.adminRoute, '/admin/workers/w1');
      expect(item.unreadCount, 3);
    });

    test('texto da resposta: assinatura e original citado', () {
      final m = AdminInboxMessage.fromJson(_messageJson());
      final text = buildAdminInboxReplyText(
        body: '  Bom dia, Ana. Vamos ver o que se passou.  ',
        signedBy: 'Henrique',
        supportEmail: 'suporte@projardim.pt',
        original: m,
      );
      expect(text, startsWith('Bom dia, Ana. Vamos ver o que se passou.'));
      expect(text, contains('Com os melhores cumprimentos,\nHenrique\n'));
      expect(text, contains('ProJardim · suporte@projardim.pt'));
      expect(text, contains('Ana Silva <ana@example.com> escreveu:'));
      expect(text, contains('> O Profissional não apareceu.'));
    });

    test('citação cortada em emails longos', () {
      final long = AdminInboxMessage.fromJson({
        ..._messageJson(),
        'body_text': List.generate(100, (i) => 'linha $i').join('\n'),
      });
      final text = buildAdminInboxReplyText(
        body: 'Ok',
        signedBy: 'H',
        supportEmail: 's@p.pt',
        original: long,
      );
      expect(
        text.split('\n').where((l) => l.startsWith('> ')).length,
        adminInboxQuoteMaxLines + 1,
      );
      expect(text, endsWith('> […]'));
    });

    test('erro da função por publicar fala da inbox-reply', () {
      expect(
        adminInviteErrorMessage(404, null, function: 'inbox-reply'),
        contains('inbox-reply'),
      );
    });
  });

  group('painel', () {
    test('Caixa de entrada na barra lateral e no registo', () {
      expect(
        AdminSection.fromLocation('/admin/caixa-entrada/m1'),
        AdminSection.inbox,
      );
      expect(adminHistoryActionLabel('view_inbox'), isNot('view_inbox'));
      expect(adminHistoryActionLabel('inbox_reply'), isNot('inbox_reply'));
    });

    Future<_FakeRepo> pumpPage(
      WidgetTester tester, {
      String? selectedId,
      Map<String, dynamic>? message,
    }) async {
      _tall(tester);
      final repo = _FakeRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminRepositoryProvider.overrideWithValue(repo),
            adminInboxProvider.overrideWith(
              (ref, _) async => [
                AdminInboxItem.fromJson({
                  'id': 'm1',
                  'from_email': 'ana@example.com',
                  'from_name': 'Ana Silva',
                  'subject': 'Dúvida sobre o pedido',
                  'snippet': 'O Profissional não apareceu.',
                  'person_id': 'p1',
                  'person_role': 'client',
                  'unread_count': 1,
                }),
              ],
            ),
            adminInboxMessageProvider.overrideWith(
              (ref, _) async =>
                  AdminInboxMessage.fromJson(message ?? _messageJson()),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(body: AdminInboxPage(selectedId: selectedId)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('lista com remetente, conta e por ler', (tester) async {
      await pumpPage(tester);
      expect(find.text('Ana Silva'), findsOneWidget);
      expect(find.text('Cliente'), findsOneWidget);
      expect(find.text('Por ler (1)'), findsOneWidget);
    });

    testWidgets('ficha: conta, anexos e resposta enviada com o original', (
      tester,
    ) async {
      final repo = await pumpPage(tester, selectedId: 'm1');
      expect(find.text('Cliente: Ana Silva'), findsOneWidget);
      expect(find.textContaining('foto.jpg'), findsOneWidget);
      expect(find.text('Abrir caso'), findsOneWidget);

      PrimaryActionButton button() =>
          tester.widget<PrimaryActionButton>(find.byType(PrimaryActionButton));
      expect(button().onPressed, isNull);

      final fields = find.byType(TextField);
      await tester.enterText(
        fields.at(fields.evaluate().length - 2),
        'Já vamos ver.',
      );
      await tester.enterText(fields.last, 'Henrique');
      await tester.pumpAndSettle();
      expect(button().onPressed, isNotNull);

      await tester.ensureVisible(find.text('Enviar resposta'));
      await tester.tap(find.text('Enviar resposta'));
      await tester.pumpAndSettle();
      expect(find.text('Responder a ana@example.com?'), findsOneWidget);
      await tester.tap(find.text('Enviar'));
      await tester.pumpAndSettle();
      expect(repo.replies, hasLength(1));
      expect(repo.replies.single.$1, 'm1');
      expect(repo.replies.single.$2, startsWith('Já vamos ver.'));
      expect(
        repo.replies.single.$2,
        contains('> O Profissional não apareceu.'),
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('com caso: mostra o número e avisa que a resposta vai para '
        'o caso', (tester) async {
      await pumpPage(
        tester,
        selectedId: 'm1',
        message: _messageJson(caseId: 'c1'),
      );
      expect(find.text('Caso #12 · aberto'), findsOneWidget);
      expect(find.text('Abrir caso'), findsNothing);
    });
  });
}
