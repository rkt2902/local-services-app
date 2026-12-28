import 'dart:ui' show Color;

import '../../../core/config/app_links.dart';
import '../../../core/theme/app_colors.dart';

/// Sítio do link "não quero receber" no HTML e no texto. A Edge Function
/// `send-invite` troca-o pelo link com o token deste envio (0085) e recusa
/// um email que não o tenha.
const adminInviteOptoutPlaceholder = '{{optout_url}}';

/// WhatsApp da ProJardim nos convites (o mesmo dos materiais de marketing).
const adminInviteWhatsApp = '961 651 756';

const adminInviteNameMax = 80;
const adminInviteSubjectMax = 150;
const adminInviteSignedByMax = 60;
const adminInviteFounderTermMax = 40;
const adminInviteReferrerMax = 60;

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Mesma regra que a `admin_invite_create` usa na BD.
bool adminInviteEmailLooksValid(String email) {
  final value = email.trim();
  return value.length <= 254 && _emailPattern.hasMatch(value);
}

/// A quem se dirige o convite: muda o rótulo do nome no formulário e a
/// frase "porque recebeu este email" no rodapé.
enum AdminInviteAudience { worker, client, partner }

/// Modelos de convite, um por situação (0088). [dbValue] é o que fica em
/// `admin_invites.template`; a lista tem de bater com
/// `admin_invite_templates()` na BD e com a Edge Function `send-invite`.
/// Todos saem com o desenho ProJardim (topo verde, botão, rodapé).
enum AdminInviteTemplate {
  founderInvite(
    'founder_invite',
    'Fundador',
    'O convite completo para Profissional fundador, com as vantagens e o '
        'Plano Pro de fundador. Para quem ainda não conhece a ProJardim.',
    AdminInviteAudience.worker,
    founder: true,
  ),
  founderAfterChat(
    'founder_after_chat',
    'Depois de uma conversa',
    'Para um Profissional com quem já falou pessoalmente ou por telefone: '
        'agradece a conversa e deixa tudo por escrito.',
    AdminInviteAudience.worker,
    founder: true,
  ),
  founderReferral(
    'founder_referral',
    'Recomendado',
    'Para um Profissional cujo contacto lhe foi dado por um colega ou '
        'cliente. Pode dizer quem o recomendou.',
    AdminInviteAudience.worker,
    founder: true,
  ),
  founderReminder(
    'founder_reminder',
    'Lembrete',
    'Uma semana depois, para quem ainda não respondeu ao convite de '
        'fundador.',
    AdminInviteAudience.worker,
    founder: true,
  ),
  proInvite(
    'pro_invite',
    'Profissional',
    'Convite normal, sem o plano de fundador. Para usar depois de fechar o '
        'grupo de fundadores.',
    AdminInviteAudience.worker,
  ),
  clientInvite(
    'client_invite',
    'Cliente',
    'Para quem precisa de serviços: explica que publicar um pedido é grátis '
        'e como funcionam as propostas.',
    AdminInviteAudience.client,
  ),
  partnerInvite(
    'partner_invite',
    'Parceiro',
    'Para empresas (combustível, equipamento, lojas) que podem dar '
        'benefícios aos Profissionais Pro+.',
    AdminInviteAudience.partner,
  ),

  /// Modelo antigo (0085), só para mostrar o histórico. Já não se envia.
  founderInvitePlain(
    'founder_invite_plain',
    'Convite só texto (antigo)',
    'Modelo antigo, substituído pelos modelos com o desenho ProJardim.',
    AdminInviteAudience.worker,
    founder: true,
    legacy: true,
  );

  const AdminInviteTemplate(
    this.dbValue,
    this.label,
    this.description,
    this.audience, {
    this.founder = false,
    this.legacy = false,
  });

  final String dbValue;
  final String label;
  final String description;
  final AdminInviteAudience audience;

  /// Fala do Plano Pro de fundador (mostra o campo da duração).
  final bool founder;

  /// Só para o histórico: não aparece na escolha nem se envia.
  final bool legacy;

  /// Modelos que se podem escolher e enviar.
  static List<AdminInviteTemplate> get sendable =>
      values.where((t) => !t.legacy).toList();

  /// O histórico oferece o lembrete de fundador depois destes.
  bool get offersFounderReminder => founder && this != founderReminder;

  /// Mostra o campo "Recomendado por".
  bool get usesReferrer => this == founderReferral;

  /// Rótulo do campo do nome no formulário.
  String get nameLabel => switch (audience) {
    AdminInviteAudience.worker => 'Nome do Profissional',
    AdminInviteAudience.client => 'Nome do cliente',
    AdminInviteAudience.partner => 'Nome da pessoa de contacto',
  };

  static AdminInviteTemplate? fromDb(String? value) {
    for (final t in values) {
      if (t.dbValue == value) return t;
    }
    return null;
  }

  /// Assuntos sugeridos (o primeiro é o de omissão). [name] é o nome do
  /// destinatário como foi escrito; [referredBy] só conta no recomendado.
  List<String> subjectOptions(String name, {String referredBy = ''}) {
    final n = name.trim().isEmpty ? '[Nome]' : name.trim();
    final ref = referredBy.trim();
    return switch (this) {
      founderInvite || founderInvitePlain => [
        'Convite para Profissional fundador da ProJardim',
        '$n, gostávamos de o ter na ProJardim',
        'Mais trabalho na sua zona, sem pagar por contacto',
      ],
      founderAfterChat => [
        'Como combinado: a ProJardim por escrito',
        '$n, obrigado pela conversa',
        'Convite para Profissional fundador da ProJardim',
      ],
      founderReferral => [
        'Recomendaram-nos o seu trabalho',
        if (ref.isNotEmpty) '$ref recomendou o seu trabalho',
        '$n, um convite para a ProJardim',
      ],
      founderReminder => [
        'Ainda tem lugar como Profissional fundador da ProJardim',
        '$n, teve oportunidade de ver o convite?',
      ],
      proInvite => [
        'Convite para a ProJardim',
        'Mais trabalho na sua zona, sem pagar por contacto',
        '$n, um convite para a ProJardim',
      ],
      clientInvite => [
        'Precisa de ajuda no jardim ou no terreno?',
        '$n, conheça a ProJardim',
        'Profissionais de jardim perto de si',
      ],
      partnerInvite => [
        'Parceria com a ProJardim',
        '$n, proposta de parceria com a ProJardim',
        'Benefícios para Profissionais de jardim da sua zona',
      ],
    };
  }
}

/// O que o admin preenche no ecrã.
class AdminInviteDraft {
  const AdminInviteDraft({
    required this.template,
    required this.recipientName,
    required this.recipientEmail,
    required this.subject,
    required this.signedBy,
    this.founderTerm = '',
    this.referredBy = '',
  });

  final AdminInviteTemplate template;
  final String recipientName;
  final String recipientEmail;
  final String subject;

  /// Quem assina ("[O seu nome]" nos textos de marketing).
  final String signedBy;

  /// Duração do Pro de fundador, ex.: "durante 12 meses". Vazio = não diz.
  final String founderTerm;

  /// Quem deu o contacto (só no modelo "Recomendado"). Vazio = "um colega".
  final String referredBy;

  /// Pronto a enviar: tudo o que a BD vai validar outra vez.
  bool get isComplete {
    final name = recipientName.trim();
    final subj = subject.trim();
    final signer = signedBy.trim();
    return name.length >= 2 &&
        name.length <= adminInviteNameMax &&
        adminInviteEmailLooksValid(recipientEmail) &&
        subj.length >= 3 &&
        subj.length <= adminInviteSubjectMax &&
        signer.length >= 2 &&
        signer.length <= adminInviteSignedByMax &&
        founderTerm.trim().length <= adminInviteFounderTermMax &&
        referredBy.trim().length <= adminInviteReferrerMax &&
        !template.legacy;
  }
}

/// Um convite pronto, em blocos: dá o HTML e o texto que se enviam e a
/// pré-visualização no painel, sempre a partir do mesmo conteúdo.
class AdminInviteMessage {
  const AdminInviteMessage({
    required this.template,
    required this.subject,
    required this.greeting,
    required this.paragraphs,
    required this.signOff,
    required this.signedBy,
    required this.signatureLines,
    required this.footerLines,
    required this.siteUrl,
    required this.siteLabel,
    this.kicker,
    this.heading,
    this.benefitsTitle,
    this.benefits = const [],
    this.founderTitle,
    this.founderBody,
    this.ctaLabel,
    this.ctaUrl,
    this.ctaHint,
    this.closingParagraphs = const [],
  });

  final AdminInviteTemplate template;
  final String subject;

  final String? kicker;
  final String? heading;
  final String greeting;
  final List<String> paragraphs;
  final String? benefitsTitle;
  final List<String> benefits;
  final String? founderTitle;
  final String? founderBody;
  final String? ctaLabel;

  /// Para onde vai o botão. Vazio: o site.
  final String? ctaUrl;
  final String? ctaHint;
  final List<String> closingParagraphs;
  final String signOff;
  final String signedBy;
  final List<String> signatureLines;

  /// Rodapé; a última frase termina com o link "não quero receber".
  final List<String> footerLines;
  final String siteUrl;
  final String siteLabel;

  static const optoutLabel = 'Não quero receber mais emails';

  /// HTML do email. Com [optoutUrl] por omissão leva o marcador que a Edge
  /// Function troca.
  String toHtml({String optoutUrl = adminInviteOptoutPlaceholder}) =>
      _designedHtml(optoutUrl);

  String get _ctaHref => ctaUrl ?? siteUrl;

  /// Versão só texto (vai sempre junto com o HTML).
  String toText({String optoutUrl = adminInviteOptoutPlaceholder}) {
    final out = StringBuffer()
      ..writeln(greeting)
      ..writeln();
    for (final p in paragraphs) {
      out
        ..writeln(p)
        ..writeln();
    }
    if (benefits.isNotEmpty) {
      if (benefitsTitle != null) out.writeln('$benefitsTitle:');
      for (final b in benefits) {
        out.writeln('- $b');
      }
      out.writeln();
    }
    if (founderTitle != null) {
      out
        ..writeln(founderTitle)
        ..writeln(founderBody ?? '')
        ..writeln();
    }
    if (ctaLabel != null) {
      out
        ..writeln('$ctaLabel: $_ctaHref')
        ..writeln();
    }
    for (final p in closingParagraphs) {
      out
        ..writeln(p)
        ..writeln();
    }
    out
      ..writeln(signOff)
      ..writeln(signedBy);
    for (final line in signatureLines) {
      out.writeln(line);
    }
    out
      ..writeln()
      ..writeln('--');
    for (final line in footerLines) {
      out.writeln(line);
    }
    out.write('$optoutLabel: $optoutUrl');
    return out.toString();
  }

  String _designedHtml(String optoutUrl) {
    final font = "'Plus Jakarta Sans',Arial,Helvetica,sans-serif";
    final primary = cssHex(AppColors.primary);
    final text = cssHex(AppColors.textPrimary);
    final muted = cssHex(AppColors.textSecondary);
    final divider = cssHex(AppColors.divider);
    final b = StringBuffer()
      ..write('<!doctype html><html lang="pt-PT"><head><meta charset="utf-8">')
      ..write(
        '<meta name="viewport" content="width=device-width,initial-scale=1">',
      )
      ..write('<title>${_esc(subject)}</title></head>')
      ..write(
        '<body style="margin:0;padding:0;background:${cssHex(AppColors.background)};">',
      )
      ..write(
        '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" '
        'border="0" style="background:${cssHex(AppColors.background)};">'
        '<tr><td align="center" style="padding:24px 12px;">',
      )
      ..write(
        '<table role="presentation" width="600" cellpadding="0" cellspacing="0" '
        'border="0" style="width:100%;max-width:600px;background:'
        '${cssHex(AppColors.surface)};border-radius:16px;border:1px solid $divider;'
        'font-family:$font;color:$text;">',
      )
      // topo
      ..write(
        '<tr><td style="background:$primary;border-radius:16px 16px 0 0;'
        'padding:28px 32px 30px;">'
        '<div style="font-size:20px;font-weight:800;color:${cssHex(AppColors.surface)};'
        'letter-spacing:-0.3px;">ProJardim</div>',
      );
    if (kicker != null) {
      b.write(
        '<div style="font-size:12px;font-weight:700;color:'
        '${cssHex(AppColors.onPrimaryMuted)};letter-spacing:1.5px;'
        'text-transform:uppercase;margin-top:22px;">${_esc(kicker!)}</div>',
      );
    }
    if (heading != null) {
      b.write(
        '<div style="font-size:26px;line-height:32px;font-weight:800;color:'
        '${cssHex(AppColors.surface)};margin-top:8px;">${_esc(heading!)}</div>',
      );
    }
    b
      ..write('</td></tr>')
      // texto
      ..write(
        '<tr><td style="padding:28px 32px 8px;font-size:15px;line-height:24px;'
        'color:$text;">',
      )
      ..write('<p style="margin:0 0 14px;">${_esc(greeting)}</p>');
    for (final p in paragraphs) {
      b.write('<p style="margin:0 0 14px;">${_linkSite(_esc(p), primary)}</p>');
    }
    b.write('</td></tr>');
    if (benefits.isNotEmpty) {
      b.write(
        '<tr><td style="padding:4px 32px 4px;">'
        '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" '
        'border="0" style="background:${cssHex(AppColors.primaryContainer)};'
        'border-radius:12px;">',
      );
      if (benefitsTitle != null) {
        b.write(
          '<tr><td style="padding:18px 20px 6px;font-size:13px;font-weight:800;'
          'color:${cssHex(AppColors.primaryPressed)};letter-spacing:1px;'
          'text-transform:uppercase;">${_esc(benefitsTitle!)}</td></tr>',
        );
      }
      b.write(
        '<tr><td style="padding:0 20px 16px;font-size:14.5px;line-height:22px;'
        'color:$text;">',
      );
      for (final item in benefits) {
        b.write(
          '<div style="padding:5px 0;"><span style="color:$primary;'
          'font-weight:800;">&#10003;</span>&nbsp; ${_esc(item)}</div>',
        );
      }
      b.write('</td></tr></table></td></tr>');
    }
    if (founderTitle != null) {
      b.write(
        '<tr><td style="padding:16px 32px 4px;">'
        '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" '
        'border="0" style="background:${cssHex(AppColors.founderSurface)};'
        'border:1px solid ${cssHex(AppColors.founderBorder)};border-radius:12px;">'
        '<tr><td style="padding:16px 20px;font-size:14.5px;line-height:22px;'
        'color:${cssHex(AppColors.founderText)};">'
        '<b style="font-size:15.5px;color:${cssHex(AppColors.founderTitle)};">'
        '${_esc(founderTitle!)}</b><br>${_esc(founderBody ?? '')}'
        '</td></tr></table></td></tr>',
      );
    }
    if (ctaLabel != null) {
      final url = _esc(_ctaHref);
      b.write(
        '<tr><td align="center" style="padding:26px 32px 6px;">'
        '<table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>'
        '<td style="background:$primary;border-radius:12px;">'
        '<a href="$url" style="display:inline-block;padding:14px 30px;font-size:16px;'
        'font-weight:800;color:${cssHex(AppColors.surface)};text-decoration:none;'
        'font-family:$font;">${_esc(ctaLabel!)}</a></td></tr></table>',
      );
      if (ctaHint != null) {
        b.write(
          '<div style="font-size:13px;color:$muted;margin-top:10px;">'
          '${_linkSite(_esc(ctaHint!), primary)}</div>',
        );
      }
      b.write('</td></tr>');
    }
    b.write(
      '<tr><td style="padding:20px 32px 8px;font-size:15px;line-height:24px;'
      'color:$text;">',
    );
    for (final p in closingParagraphs) {
      b.write('<p style="margin:0 0 14px;">${_linkSite(_esc(p), primary)}</p>');
    }
    b
      ..write('<p style="margin:0 0 4px;">${_esc(signOff)}</p>')
      ..write(
        '<p style="margin:0;font-weight:700;">${_esc(signedBy)}'
        '<br><span style="font-weight:400;color:$muted;">ProJardim</span></p>',
      )
      ..write('</td></tr>')
      // rodapé
      ..write(
        '<tr><td style="padding:22px 32px 26px;border-top:1px solid $divider;'
        'font-size:12px;line-height:18px;color:$muted;">',
      )
      ..write(_footerHtml(optoutUrl, muted))
      ..write('</td></tr></table></td></tr></table></body></html>');
    return b.toString();
  }

  String _footerHtml(String optoutUrl, String color) {
    final link =
        '<a href="${_esc(optoutUrl)}" style="color:$color;'
        'text-decoration:underline;">$optoutLabel</a>.';
    return [...footerLines.map(_esc), link].join('<br>');
  }

  /// Torna "projardim.pt" (sozinho no texto) num link para o site.
  String _linkSite(String escaped, String color) => escaped.replaceFirst(
    RegExp(r'(?<![@\w.])' + RegExp.escape(siteLabel) + r'(?![\w])'),
    '<a href="${_esc(siteUrl)}" style="color:$color;font-weight:700;'
    'text-decoration:none;">$siteLabel</a>',
  );
}

/// `#RRGGBB` de uma cor do design system, para o HTML do email.
String cssHex(Color color) {
  final rgb = color.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

String _esc(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

/// Link do WhatsApp da ProJardim (botão do convite a parceiros).
String get adminInviteWhatsAppUrl =>
    'https://wa.me/351${adminInviteWhatsApp.replaceAll(' ', '')}';

/// Monta o convite a partir do que o admin preencheu.
AdminInviteMessage buildAdminInvite(
  AdminInviteDraft draft, {
  String? siteUrl,
  String? supportEmail,
}) {
  final url = siteUrl ?? AppLinks.emailSiteUrl;
  final label = Uri.tryParse(url)?.host.isNotEmpty == true
      ? Uri.parse(url).host
      : url;
  final support = supportEmail ?? AppLinks.supportEmail;
  final name = draft.recipientName.trim().isEmpty
      ? '[Nome]'
      : draft.recipientName.trim();
  final signer = draft.signedBy.trim().isEmpty
      ? '[O seu nome]'
      : draft.signedBy.trim();
  final term = draft.founderTerm.trim();
  final referrer = draft.referredBy.trim();
  final pro = term.isEmpty ? 'o Plano Pro grátis' : 'o Plano Pro grátis $term';
  final greeting = 'Bom dia, $name.';
  final subject = draft.subject.trim();
  final footerContacts =
      'ProJardim · $label · $support · WhatsApp $adminInviteWhatsApp';
  final why = switch (draft.template.audience) {
    AdminInviteAudience.worker =>
      'Recebeu este email porque achamos que a ProJardim pode ser útil ao '
          'seu trabalho. Se não quiser receber mais mensagens nossas, basta '
          'responder com "não" ou usar o link:',
    AdminInviteAudience.client =>
      'Recebeu este email porque achamos que a ProJardim lhe pode ser útil. '
          'Se não quiser receber mais mensagens nossas, basta responder com '
          '"não" ou usar o link:',
    AdminInviteAudience.partner =>
      'Recebeu este email porque achamos que uma parceria pode interessar à '
          'sua empresa. Se não quiser receber mais mensagens nossas, basta '
          'responder com "não" ou usar o link:',
  };
  final footer = [footerContacts, why];
  const signature = ['ProJardim'];
  const signOff = 'Com os melhores cumprimentos,';

  const whatIsIt =
      'A ProJardim é uma app que liga clientes a Profissionais de jardim, '
      'terrenos, agricultura e floresta. O cliente publica o que precisa, os '
      'Profissionais da zona recebem o aviso e enviam a sua proposta. Depois, '
      'tudo se combina pelo WhatsApp, como já faz hoje.';
  const workerBenefitsTitle = 'O que a ProJardim oferece';
  const workerBenefits = [
    'Pedidos de clientes perto de si, dos serviços que escolher',
    'Sem pagar por contacto e sem comissões sobre o trabalho',
    'Propostas por hora, valor fechado ou por dias',
    'Agenda, pedidos de ajudantes e avaliações dos clientes',
    'Cartão com QR para os clientes que já tem lhe pedirem trabalho pela app',
  ];
  final founderTitle = 'Como fundador, tem $pro.';
  const founderBody =
      'Trabalhos sem limite, selo Pro no perfil, cartão em PDF e painel de '
      'ganhos. Em troca, pedimos apenas que use a app e nos diga o que falta.';
  const workerCta = 'Criar a minha conta';
  final workerCtaHint = 'Ou abra $label no telemóvel e escolha "Profissional".';
  final founderClosing =
      'Depois de criar a conta, basta responder a este email ou enviar uma '
      'mensagem para o WhatsApp $adminInviteWhatsApp para ativarmos o plano '
      'de fundador. Se preferir, também lhe podemos mostrar a app '
      'pessoalmente ou numa chamada rápida.';

  AdminInviteMessage message({
    required String kicker,
    required String heading,
    required List<String> paragraphs,
    String? benefitsTitle,
    List<String> benefits = const [],
    bool withFounderBox = false,
    required String ctaLabel,
    String? ctaUrl,
    String? ctaHint,
    List<String> closingParagraphs = const [],
    String signOffText = signOff,
  }) => AdminInviteMessage(
    template: draft.template,
    subject: subject,
    kicker: kicker,
    heading: heading,
    greeting: greeting,
    paragraphs: paragraphs,
    benefitsTitle: benefitsTitle,
    benefits: benefits,
    founderTitle: withFounderBox ? founderTitle : null,
    founderBody: withFounderBox ? founderBody : null,
    ctaLabel: ctaLabel,
    ctaUrl: ctaUrl,
    ctaHint: ctaHint,
    closingParagraphs: closingParagraphs,
    signOff: signOffText,
    signedBy: signer,
    signatureLines: signature,
    footerLines: footer,
    siteUrl: url,
    siteLabel: label,
  );

  switch (draft.template) {
    case AdminInviteTemplate.founderInvite:
    case AdminInviteTemplate.founderInvitePlain:
      return message(
        kicker: 'Convite · Profissional fundador',
        heading: 'Mais trabalho na sua zona, sem pagar por cada contacto.',
        paragraphs: const [
          'Estamos a lançar a ProJardim, uma app que liga clientes a '
              'Profissionais de jardim, terrenos, agricultura e floresta. O '
              'cliente publica o que precisa, os Profissionais da zona recebem '
              'o aviso e enviam a sua proposta. Depois, tudo se combina pelo '
              'WhatsApp, como já faz hoje.',
          'Antes de abrirmos ao público, queremos contar com um pequeno grupo '
              'de Profissionais fundadores. Gostávamos muito que fizesse parte '
              'dele.',
        ],
        benefitsTitle: workerBenefitsTitle,
        benefits: workerBenefits,
        withFounderBox: true,
        ctaLabel: workerCta,
        ctaHint: workerCtaHint,
        closingParagraphs: [founderClosing],
      );
    case AdminInviteTemplate.founderAfterChat:
      return message(
        kicker: 'Convite · Profissional fundador',
        heading: 'Obrigado pela conversa. Fica aqui tudo por escrito.',
        paragraphs: const [
          'Foi um gosto falar consigo. Como combinado, deixo aqui o resumo da '
              'ProJardim, para ver com calma.',
          whatIsIt,
          'Antes de abrirmos ao público, estamos a juntar um pequeno grupo de '
              'Profissionais fundadores, e gostávamos muito de contar consigo.',
        ],
        benefitsTitle: workerBenefitsTitle,
        benefits: workerBenefits,
        withFounderBox: true,
        ctaLabel: workerCta,
        ctaHint: workerCtaHint,
        closingParagraphs: [
          'Se surgir alguma dúvida ao criar a conta, basta responder a este '
              'email ou enviar mensagem para o WhatsApp $adminInviteWhatsApp. '
              'Depois ativamos logo o plano de fundador.',
        ],
      );
    case AdminInviteTemplate.founderReferral:
      return message(
        kicker: 'Convite · Profissional fundador',
        heading: 'Recomendaram-nos o seu trabalho.',
        paragraphs: [
          referrer.isEmpty
              ? 'Um colega deu-nos o seu contacto e falou bem do seu trabalho. '
                    'Por isso, queremos deixar-lhe um convite pessoal.'
              : '$referrer deu-nos o seu contacto e falou bem do seu '
                    'trabalho. Por isso, queremos deixar-lhe um convite '
                    'pessoal.',
          whatIsIt,
          'Antes de abrirmos ao público, estamos a juntar um pequeno grupo de '
              'Profissionais fundadores. Gostávamos muito que fizesse parte '
              'dele.',
        ],
        benefitsTitle: workerBenefitsTitle,
        benefits: workerBenefits,
        withFounderBox: true,
        ctaLabel: workerCta,
        ctaHint: workerCtaHint,
        closingParagraphs: [founderClosing],
      );
    case AdminInviteTemplate.founderReminder:
      return message(
        kicker: 'Lembrete · Profissional fundador',
        heading: 'Ainda tem lugar no grupo de fundadores.',
        paragraphs: const [
          'Escrevo só para saber se teve oportunidade de ver o convite para a '
              'ProJardim. Ainda temos lugar no grupo de Profissionais '
              'fundadores.',
        ],
        withFounderBox: true,
        ctaLabel: workerCta,
        ctaHint: workerCtaHint,
        closingParagraphs: const [
          'Se for mais fácil, podemos mostrar a app em 10 minutos, '
              'pessoalmente ou por chamada. Basta responder a este email.',
        ],
        signOffText: 'Obrigado,',
      );
    case AdminInviteTemplate.proInvite:
      return message(
        kicker: 'Convite · Profissionais',
        heading: 'Mais trabalho na sua zona, sem pagar por cada contacto.',
        paragraphs: const [
          whatIsIt,
          'Criar a conta é grátis. O Plano Grátis inclui até 5 trabalhos novos '
              'por mês, agenda e cartão com QR. Se precisar de mais, pode '
              'passar ao Plano Pro quando quiser.',
        ],
        benefitsTitle: workerBenefitsTitle,
        benefits: workerBenefits,
        ctaLabel: workerCta,
        ctaHint: workerCtaHint,
        closingParagraphs: [
          'Se tiver dúvidas, basta responder a este email ou enviar mensagem '
              'para o WhatsApp $adminInviteWhatsApp. Também lhe podemos '
              'mostrar a app numa chamada rápida.',
        ],
      );
    case AdminInviteTemplate.clientInvite:
      return message(
        kicker: 'Convite · Clientes',
        heading: 'Profissionais de jardim e terrenos perto de si.',
        paragraphs: const [
          'A ProJardim é uma app gratuita para quem precisa de serviços de '
              'jardim, terrenos, agricultura ou floresta. Descreva o que '
              'precisa, os Profissionais da zona enviam as suas propostas e '
              'escolhe a que preferir.',
        ],
        benefitsTitle: 'Como funciona',
        benefits: const [
          'Publicar um pedido é grátis e demora poucos minutos',
          'Recebe propostas de Profissionais da sua zona',
          'Vê as avaliações de outros clientes antes de escolher',
          'Combina os detalhes diretamente pelo WhatsApp',
          'Sem compromisso: só aceita a proposta que lhe convier',
        ],
        ctaLabel: 'Publicar um pedido',
        ctaHint: 'Ou abra $label no telemóvel e escolha "Cliente".',
        closingParagraphs: const [
          'Se tiver alguma dúvida, basta responder a este email.',
        ],
      );
    case AdminInviteTemplate.partnerInvite:
      return message(
        kicker: 'Convite · Parceiros',
        heading: 'Chegue aos Profissionais de jardim e floresta da sua zona.',
        paragraphs: const [
          'A ProJardim é uma app que liga clientes a Profissionais de jardim, '
              'terrenos, agricultura e floresta.',
          'Os Profissionais com Plano Pro+ têm acesso a benefícios de '
              'parceiros: descontos e condições especiais em combustível, '
              'equipamento, ferramentas e outros produtos de que precisam no '
              'dia a dia. Gostávamos que a sua empresa fosse um desses '
              'parceiros.',
        ],
        benefitsTitle: 'O que ganha como parceiro',
        benefits: const [
          'A sua empresa aparece na app aos Profissionais da zona',
          'Clientes profissionais, que compram com regularidade',
          'As condições do benefício são definidas por si',
          'Avisamos os Profissionais quando entra um parceiro novo',
        ],
        ctaLabel: 'Falar connosco pelo WhatsApp',
        ctaUrl: adminInviteWhatsAppUrl,
        closingParagraphs: const [
          'Se preferir, basta responder a este email e marcamos uma conversa '
              'curta, pessoalmente ou por telefone.',
        ],
      );
  }
}
