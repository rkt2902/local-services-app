import 'package:intl/intl.dart';

import 'admin_invite_models.dart';

/// Filtro da caixa de entrada (`admin_list_inbox`, 0086).
enum AdminInboxBox {
  inbox('inbox', 'Entrada'),
  unread('unread', 'Por ler'),
  archived('archived', 'Arquivados'),
  all('all', 'Todos');

  const AdminInboxBox(this.value, this.label);

  final String value;
  final String label;
}

typedef AdminInboxQuery = ({AdminInboxBox box, String search});

/// Conta da app de quem escreveu (pelo email), se existir.
class AdminInboxPerson {
  const AdminInboxPerson({required this.id, this.name, this.role});

  final String id;
  final String? name;

  /// 'client' ou 'worker'.
  final String? role;

  String get roleLabel => switch (role) {
    'worker' => 'Profissional',
    'client' => 'Cliente',
    _ => 'Conta',
  };

  /// Ficha da pessoa no painel.
  String get adminRoute =>
      role == 'worker' ? '/admin/workers/$id' : '/admin/clientes/$id';

  static AdminInboxPerson? fromJson(Map<String, dynamic> json) {
    final id = json['person_id'] as String?;
    if (id == null) return null;
    return AdminInboxPerson(
      id: id,
      name: json['person_name'] as String?,
      role: json['person_role'] as String?,
    );
  }
}

/// Uma linha da lista.
class AdminInboxItem {
  const AdminInboxItem({
    required this.id,
    required this.fromEmail,
    required this.subject,
    required this.snippet,
    this.fromName,
    this.receivedAt,
    this.readAt,
    this.archivedAt,
    this.repliedAt,
    this.caseId,
    this.caseNumber,
    this.person,
    this.invited = false,
    this.attachments = 0,
    this.unreadCount = 0,
    this.totalCount = 0,
  });

  final String id;
  final String fromEmail;
  final String? fromName;
  final String subject;
  final String snippet;
  final DateTime? receivedAt;
  final DateTime? readAt;
  final DateTime? archivedAt;
  final DateTime? repliedAt;
  final String? caseId;
  final int? caseNumber;
  final AdminInboxPerson? person;

  /// Já recebeu um convite por email (0085).
  final bool invited;
  final int attachments;

  /// Por ler na caixa toda (igual em todas as linhas).
  final int unreadCount;
  final int totalCount;

  bool get unread => readAt == null;
  String get senderLabel =>
      (fromName?.trim().isNotEmpty ?? false) ? fromName!.trim() : fromEmail;

  factory AdminInboxItem.fromJson(Map<String, dynamic> json) => AdminInboxItem(
    id: json['id'] as String,
    fromEmail: (json['from_email'] as String?) ?? '',
    fromName: json['from_name'] as String?,
    subject: (json['subject'] as String?) ?? '',
    snippet: (json['snippet'] as String?) ?? '',
    receivedAt: _date(json['received_at']),
    readAt: _date(json['read_at']),
    archivedAt: _date(json['archived_at']),
    repliedAt: _date(json['replied_at']),
    caseId: json['case_id'] as String?,
    caseNumber: _intOrNull(json['case_number']),
    person: AdminInboxPerson.fromJson(json),
    invited: json['invited'] == true,
    attachments: _intOrNull(json['attachments']) ?? 0,
    unreadCount: _intOrNull(json['unread_count']) ?? 0,
    totalCount: _intOrNull(json['total_count']) ?? 0,
  );
}

class AdminInboxAttachment {
  const AdminInboxAttachment({required this.filename, this.size = 0});

  final String filename;
  final int size;
}

class AdminInboxReply {
  const AdminInboxReply({
    required this.id,
    required this.bodyText,
    required this.status,
    this.error,
    this.createdAt,
    this.sentAt,
    this.adminEmail,
  });

  final String id;
  final String bodyText;
  final AdminInviteStatus status;
  final String? error;
  final DateTime? createdAt;
  final DateTime? sentAt;
  final String? adminEmail;

  factory AdminInboxReply.fromJson(Map<String, dynamic> json) =>
      AdminInboxReply(
        id: json['id'] as String,
        bodyText: (json['body_text'] as String?) ?? '',
        status: AdminInviteStatus.fromDb(json['status'] as String?),
        error: json['error'] as String?,
        createdAt: _date(json['created_at']),
        sentAt: _date(json['sent_at']),
        adminEmail: json['admin_email'] as String?,
      );
}

/// Ficha de um email (`admin_get_inbox`).
class AdminInboxMessage {
  const AdminInboxMessage({
    required this.id,
    required this.fromEmail,
    required this.subject,
    required this.bodyText,
    this.fromName,
    this.toEmail,
    this.receivedAt,
    this.archivedAt,
    this.caseId,
    this.caseNumber,
    this.caseStatus,
    this.person,
    this.invited = false,
    this.optedOut = false,
    this.earlierCount = 0,
    this.attachments = const [],
    this.replies = const [],
  });

  final String id;
  final String fromEmail;
  final String? fromName;
  final String? toEmail;
  final String subject;
  final String bodyText;
  final DateTime? receivedAt;
  final DateTime? archivedAt;
  final String? caseId;
  final int? caseNumber;
  final String? caseStatus;
  final AdminInboxPerson? person;
  final bool invited;

  /// Pediu para não receber convites (não impede responder).
  final bool optedOut;

  /// Outros emails desta pessoa na caixa.
  final int earlierCount;
  final List<AdminInboxAttachment> attachments;
  final List<AdminInboxReply> replies;

  bool get archived => archivedAt != null;
  String get senderLabel =>
      (fromName?.trim().isNotEmpty ?? false) ? fromName!.trim() : fromEmail;

  factory AdminInboxMessage.fromJson(Map<String, dynamic> json) =>
      AdminInboxMessage(
        id: json['id'] as String,
        fromEmail: (json['from_email'] as String?) ?? '',
        fromName: json['from_name'] as String?,
        toEmail: json['to_email'] as String?,
        subject: (json['subject'] as String?) ?? '',
        bodyText: (json['body_text'] as String?) ?? '',
        receivedAt: _date(json['received_at']),
        archivedAt: _date(json['archived_at']),
        caseId: json['case_id'] as String?,
        caseNumber: _intOrNull(json['case_number']),
        caseStatus: json['case_status'] as String?,
        person: AdminInboxPerson.fromJson(json),
        invited: json['invited'] == true,
        optedOut: json['opted_out'] == true,
        earlierCount: _intOrNull(json['earlier_count']) ?? 0,
        attachments: [
          for (final a in (json['attachments'] as List?) ?? const [])
            if (a is Map)
              AdminInboxAttachment(
                filename: (a['filename'] as String?) ?? 'anexo',
                size: _intOrNull(a['size']) ?? 0,
              ),
        ],
        replies: [
          for (final r in (json['replies'] as List?) ?? const [])
            if (r is Map) AdminInboxReply.fromJson(r.cast<String, dynamic>()),
        ],
      );
}

/// Máximo de linhas do email original citadas na resposta.
const adminInboxQuoteMaxLines = 40;

/// Texto da resposta: o que o admin escreveu, a assinatura e o email
/// original citado (com "> "), como num programa de email.
String buildAdminInboxReplyText({
  required String body,
  required String signedBy,
  required String supportEmail,
  required AdminInboxMessage original,
}) {
  final out = StringBuffer()
    ..writeln(body.trim())
    ..writeln()
    ..writeln('Com os melhores cumprimentos,');
  final signer = signedBy.trim();
  if (signer.isNotEmpty) out.writeln(signer);
  out.writeln('ProJardim · $supportEmail');
  final quoted = original.bodyText.trim().split('\n');
  if (quoted.isNotEmpty && quoted.first.trim().isNotEmpty) {
    final when = original.receivedAt == null
        ? ''
        : 'A ${DateFormat('dd/MM/yyyy, HH:mm').format(original.receivedAt!)}, ';
    final who = original.fromName?.trim().isNotEmpty ?? false
        ? '${original.fromName!.trim()} <${original.fromEmail}>'
        : original.fromEmail;
    out
      ..writeln()
      ..writeln('$when$who escreveu:');
    for (final line in quoted.take(adminInboxQuoteMaxLines)) {
      out.writeln('> $line');
    }
    if (quoted.length > adminInboxQuoteMaxLines) out.writeln('> […]');
  }
  return out.toString().trimRight();
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

int? _intOrNull(Object? value) => switch (value) {
  final int v => v,
  final num v => v.toInt(),
  final String v => int.tryParse(v),
  _ => null,
};
