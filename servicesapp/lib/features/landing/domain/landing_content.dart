import 'package:flutter/material.dart';

import '../../worker/application/worker_plan_features.dart';
import '../../../core/constants/enums.dart';

/// Textos da página de entrada pública (`/`), mostrada a quem ainda não
/// entrou, na web e nas apps. Tom formal (3.ª pessoa, sem "tu") e
/// "Profissional", como no resto da app.
///
/// As 4 áreas são texto de apresentação (a marca cobre jardim, terrenos,
/// agricultura e floresta, decisão de 17/11), não o catálogo: quem visita
/// ainda não tem sessão e `service_types` só se lê com sessão. Nenhum ecrã
/// escolhe serviços a partir daqui; o catálogo continua a vir de
/// `serviceTypesProvider`.
abstract final class LandingContent {
  const LandingContent._();

  static const heroEyebrow = 'JÁ DISPONÍVEL';
  static const heroTitleLead = 'Peça propostas a Profissionais ';
  static const heroTitleAccent = 'da sua zona.';
  static const heroBody =
      'Jardim, terrenos, agricultura e floresta. Publique o pedido de graça, '
      'compare preços e avaliações e escolha com calma.';
  static const heroChecks = [
    'Grátis para quem pede',
    'Sem comissões',
    'Contacto direto por WhatsApp',
  ];

  static const stats = [
    LandingStat('0 €', 'para publicar pedidos e receber propostas'),
    LandingStat('0 %', 'de comissão sobre o valor do trabalho'),
    LandingStat('Por hora', 'ou valor fechado, à escolha do Profissional'),
    LandingStat('WhatsApp', 'para combinar os pormenores diretamente'),
  ];

  static const areasEyebrow = 'O QUE PODE PEDIR';
  static const areasTitleLead = 'Do relvado ';
  static const areasTitleAccent = 'ao pinhal.';
  static const areasBody = 'Um só sítio para todo o tipo de trabalho na terra.';
  static const areas = [
    LandingFeature(
      Icons.yard_outlined,
      'Jardim',
      'Corte de relva, sebes, podas e rega.',
    ),
    LandingFeature(
      Icons.grass_outlined,
      'Terrenos',
      'Limpeza de terreno e roçagem de mato.',
    ),
    LandingFeature(
      Icons.agriculture_outlined,
      'Agricultura',
      'Lavrar, fresar, horta e vindima.',
    ),
    LandingFeature(
      Icons.forest_outlined,
      'Floresta',
      'Abate de árvores e gestão de combustível.',
    ),
  ];

  static const howEyebrow = 'COMO FUNCIONA';
  static const howTitle = 'Simples para quem pede e para quem faz.';

  static const clientSteps = [
    LandingStep(
      'Publique o pedido',
      'Escolha o serviço, a data e o local. Pode juntar fotos. É grátis.',
    ),
    LandingStep(
      'Receba propostas',
      'Profissionais da zona respondem com o preço, por hora ou valor '
          'fechado, e o tempo previsto.',
    ),
    LandingStep(
      'Escolha com calma',
      'Compare preços e avaliações lado a lado e aceite a proposta que '
          'preferir.',
    ),
    LandingStep(
      'Combine e avalie',
      'Fale com o Profissional por WhatsApp. No fim, a sua avaliação ajuda '
          'os outros clientes.',
    ),
  ];

  static const workerSteps = [
    LandingStep(
      'Crie o perfil',
      'Indique os serviços que faz e a área onde trabalha, até 50 km.',
    ),
    LandingStep(
      'Receba pedidos da zona',
      'Veja os pedidos perto de si, com fotos, área e data pretendida.',
    ),
    LandingStep(
      'Envie a sua proposta',
      'O preço é seu: por hora ou valor fechado, com a validade que '
          'escolher.',
    ),
    LandingStep(
      'Organize o trabalho',
      'Tudo na Agenda, com os trabalhos da app e os de fora dela.',
    ),
  ];

  static const workersEyebrow = 'PARA PROFISSIONAIS';
  static const workersTitleLead = 'O trabalho é seu. ';
  static const workersTitleAccent = 'O valor também.';
  static const workersBody =
      'Não se paga por contacto nem por pedido, e a ProJardim não fica com '
      'nenhuma parte do que cobra ao cliente.';
  static const workerFeatures = [
    LandingFeature(
      Icons.calendar_month_outlined,
      'Agenda',
      'Hoje, semana e mês, com avisos quando dois trabalhos se sobrepõem.',
    ),
    LandingFeature(
      Icons.qr_code_2_outlined,
      'Cartão digital',
      'Um cartão com QR e link para os clientes lhe pedirem orçamento '
          'diretamente.',
    ),
    LandingFeature(
      Icons.groups_outlined,
      'Ajudantes',
      'Para trabalhos maiores, peça ajudantes a outros Profissionais.',
    ),
    LandingFeature(
      Icons.star_outline_rounded,
      'Avaliações',
      'Cada trabalho bem feito conta para a sua média e para ser escolhido.',
    ),
  ];
  static const workersCta = 'Criar conta de Profissional';

  static const plansEyebrow = 'PLANOS PARA PROFISSIONAIS';
  static const plansTitle = 'Comece no plano Grátis.';
  static const plansBody =
      'Para quem pede um serviço, a ProJardim é sempre grátis. Nenhum plano '
      'cobra comissões.';
  static const plansNote =
      'Os planos Pro e Pro+ contratam-se diretamente com a equipa ProJardim. '
      'Fale connosco para saber mais.';
  static const plans = [
    LandingPlan(WorkerPlanTier.free, 'Para começar e experimentar.'),
    LandingPlan(
      WorkerPlanTier.pro,
      'Para quem trabalha todas as semanas.',
      highlighted: true,
    ),
    LandingPlan(WorkerPlanTier.proPlus, 'Com os benefícios dos parceiros.'),
  ];

  static const foundersTitle = 'Profissionais fundadores';
  static const foundersBody =
      'Procuramos os primeiros Profissionais da ProJardim. Quem entrar agora '
      'fica com o Plano Pro grátis. Fale connosco pelo WhatsApp para saber '
      'como.';

  static const faqTitle = 'Dúvidas frequentes';
  static const faq = [
    LandingFaq(
      'Quanto custa para quem pede um serviço?',
      'Nada. Publicar pedidos, receber propostas e escolher o Profissional é '
          'sempre grátis.',
    ),
    LandingFaq(
      'A ProJardim fica com uma parte do valor?',
      'Não. Não há comissões nem pagamento por contacto. O valor que o '
          'Profissional propõe é o valor que recebe.',
    ),
    LandingFaq(
      'Como se paga o trabalho?',
      'Diretamente ao Profissional, da forma que combinarem. A app não '
          'processa pagamentos.',
    ),
    LandingFaq(
      'Como fala com o Profissional?',
      'Depois de aceitar uma proposta, pode falar com o Profissional por '
          'WhatsApp, com um toque, para acertar os pormenores.',
    ),
    LandingFaq(
      'Como escolhe a melhor proposta?',
      'Cada proposta mostra o preço, a duração prevista e as avaliações do '
          'Profissional. A app assinala a recomendada entre quem já tem '
          'várias avaliações.',
    ),
    LandingFaq(
      'Em que zonas funciona?',
      'Em Portugal. Cada Profissional escolhe a área onde trabalha, até 50 '
          'km, e recebe os pedidos dessa zona.',
    ),
    LandingFaq(
      'Funciona no telemóvel e no computador?',
      'Sim, em qualquer browser. No iPhone, abra projardim.pt no Safari e '
          'escolha "Adicionar ao ecrã principal" para a ter como uma app. A '
          'versão Android para a Google Play está a caminho.',
    ),
    LandingFaq(
      'É Profissional. Como começa?',
      'Crie a conta, escolha "Profissional" e indique os serviços e a área '
          'onde trabalha. Começa no plano Grátis e pode mudar quando quiser.',
    ),
  ];

  static const contactTitle = 'Fale connosco';
  static const contactBody =
      'Tem uma dúvida ou quer ser um dos primeiros Profissionais? Escreva-nos.';

  static const finalTitle = 'Pronto para começar?';
  static const finalBody =
      'Crie a conta em menos de um minuto, como cliente ou como Profissional.';
}

class LandingStat {
  const LandingStat(this.value, this.label);
  final String value;
  final String label;
}

class LandingFeature {
  const LandingFeature(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

class LandingStep {
  const LandingStep(this.title, this.body);
  final String title;
  final String body;
}

class LandingFaq {
  const LandingFaq(this.question, this.answer);
  final String question;
  final String answer;
}

class LandingPlan {
  const LandingPlan(this.tier, this.tagline, {this.highlighted = false});
  final WorkerPlanTier tier;
  final String tagline;
  final bool highlighted;

  /// O que o plano inclui, tirado da mesma tabela da folha "Plano" do
  /// Profissional ([workerPlanFeatureRows]), para os dois sítios nunca
  /// dizerem coisas diferentes.
  List<String> get features => [
        for (final row in workerPlanFeatureRows())
          if (row.valueFor(tier) == planIncluded)
            row.label
          else if (row.valueFor(tier) != planNotIncluded)
            '${row.label}: ${row.valueFor(tier)}',
      ];
}
