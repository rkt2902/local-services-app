import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_filter_chip.dart';
import '../../../../core/widgets/app_motion.dart';
import '../../../../core/widgets/app_whatsapp_button.dart';
import '../../domain/landing_content.dart';
import 'landing_parts.dart';

// ── Números ("0 €", "0 %", ...) ─────────────────────────────────────────────

class LandingStatsSection extends StatelessWidget {
  const LandingStatsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final wide = landingIsWide(context);
    return LandingSection(
      bottom: 0,
      child: LandingGrid(
        columns: wide ? 4 : 2,
        spacing: wide ? AppSpacing.md : AppSpacing.sm,
        children: [
          for (final stat in LandingContent.stats)
            LandingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      stat.value,
                      style: textTheme.displaySmall?.copyWith(
                        fontSize: AppTypography.landingStatSize,
                        color: AppColors.primary,
                        letterSpacing: -0.8,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    stat.label,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Áreas (jardim, terrenos, agricultura, floresta) ─────────────────────────

class LandingAreasSection extends StatelessWidget {
  const LandingAreasSection({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    return LandingSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LandingEyebrow(LandingContent.areasEyebrow),
          const SizedBox(height: AppSpacing.sm),
          const LandingTitle(
            lead: LandingContent.areasTitleLead,
            accent: LandingContent.areasTitleAccent,
          ),
          const SizedBox(height: AppSpacing.sm),
          const LandingBody(LandingContent.areasBody),
          const SizedBox(height: AppSpacing.lg),
          LandingGrid(
            columns: wide ? 4 : 2,
            spacing: wide ? AppSpacing.md : AppSpacing.sm,
            children: [
              for (final area in LandingContent.areas)
                _FeatureCard(feature: area),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.feature});

  final LandingFeature feature;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LandingCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LandingIconBox(feature.icon),
          const SizedBox(height: AppSpacing.sm),
          Text(
            feature.title,
            style: textTheme.titleLarge?.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            feature.body,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Como funciona (clientes / Profissionais) ────────────────────────────────

enum LandingAudience { client, worker }

class LandingHowSection extends StatelessWidget {
  const LandingHowSection({
    super.key,
    required this.audience,
    required this.onAudienceChanged,
  });

  final LandingAudience audience;
  final ValueChanged<LandingAudience> onAudienceChanged;

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    final isClient = audience == LandingAudience.client;
    final steps =
        isClient ? LandingContent.clientSteps : LandingContent.workerSteps;
    final phone = LandingPhone(
      asset: isClient ? 'c-criar-1' : 'w-oportunidade',
      semanticLabel: isClient
          ? 'Ecrã da app: criar pedido, escolher o serviço'
          : 'Ecrã da app: detalhe de um pedido, com o botão Enviar proposta',
    );
    final stepsList = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          _StepRow(number: i + 1, step: steps[i]),
        ],
      ],
    );

    return LandingSection(
      background: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LandingEyebrow(LandingContent.howEyebrow),
          const SizedBox(height: AppSpacing.sm),
          const LandingTitle(lead: LandingContent.howTitle),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppFilterChip(
                label: 'Para clientes',
                selected: isClient,
                leadingIcon: Icons.home_outlined,
                onPressed: () => onAudienceChanged(LandingAudience.client),
              ),
              AppFilterChip(
                label: 'Para Profissionais',
                selected: !isClient,
                leadingIcon: Icons.handyman_outlined,
                onPressed: () => onAudienceChanged(LandingAudience.worker),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppFadeThroughSwitcher(
            switchKey: audience,
            child: wide
                ? Row(
                    key: ValueKey(audience),
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: stepsList),
                      const SizedBox(width: AppSpacing.xl),
                      phone,
                    ],
                  )
                : Column(
                    key: ValueKey(audience),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      stepsList,
                      const SizedBox(height: AppSpacing.lg),
                      Center(child: phone),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.step});

  final int number;
  final LandingStep step;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: AppSizes.landingStepBadge,
          height: AppSizes.landingStepBadge,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.surface,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step.title,
                style: textTheme.titleLarge
                    ?.copyWith(color: AppColors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                step.body,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Para Profissionais ──────────────────────────────────────────────────────

class LandingWorkersSection extends StatelessWidget {
  const LandingWorkersSection({super.key, required this.onSignup});

  final VoidCallback onSignup;

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LandingEyebrow(LandingContent.workersEyebrow),
        const SizedBox(height: AppSpacing.sm),
        const LandingTitle(
          lead: LandingContent.workersTitleLead,
          accent: LandingContent.workersTitleAccent,
        ),
        const SizedBox(height: AppSpacing.sm),
        const LandingBody(LandingContent.workersBody),
        const SizedBox(height: AppSpacing.lg),
        LandingGrid(
          columns: 2,
          spacing: AppSpacing.sm,
          children: [
            for (final feature in LandingContent.workerFeatures)
              _FeatureCard(feature: feature),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        LandingFilledButton(
          label: LandingContent.workersCta,
          icon: Icons.arrow_forward_rounded,
          onPressed: onSignup,
        ),
      ],
    );
    const phones = LandingPhonePair(
      front: 'w-agenda',
      back: 'w-cartao',
      frontLabel: 'Ecrã da app: Agenda do Profissional',
      backLabel: 'Ecrã da app: cartão digital do Profissional com QR',
    );

    return LandingSection(
      background: AppColors.primaryContainer,
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: text),
                const SizedBox(width: AppSpacing.xl),
                phones,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                text,
                const SizedBox(height: AppSpacing.xl),
                const Center(child: phones),
              ],
            ),
    );
  }
}

// ── Planos ──────────────────────────────────────────────────────────────────

class LandingPlansSection extends StatelessWidget {
  const LandingPlansSection({super.key, required this.onContact});

  final VoidCallback onContact;

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    final cards = [
      for (final plan in LandingContent.plans) _PlanCard(plan: plan),
    ];
    return LandingSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LandingEyebrow(LandingContent.plansEyebrow),
          const SizedBox(height: AppSpacing.sm),
          const LandingTitle(lead: LandingContent.plansTitle),
          const SizedBox(height: AppSpacing.sm),
          const LandingBody(LandingContent.plansBody),
          const SizedBox(height: AppSpacing.lg),
          if (wide)
            LandingGrid(columns: 3, children: cards)
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  cards[i],
                ],
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            LandingContent.plansNote,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: LandingOutlinedButton(
              label: 'Saber mais sobre os planos',
              icon: appWhatsAppIcon,
              onPressed: onContact,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _FoundersBanner(),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});

  final LandingPlan plan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LandingCard(
      borderColor: plan.highlighted ? AppColors.primary : AppColors.divider,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                plan.tier.label,
                style: textTheme.displaySmall?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              if (plan.highlighted) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'Recomendado',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            plan.tagline,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final feature in plan.features)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: AppSizes.inlineIcon,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      feature,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textStrong,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FoundersBanner extends StatelessWidget {
  const _FoundersBanner();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LandingCard(
      color: AppColors.founderSurface,
      borderColor: AppColors.founderBorder,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.workspace_premium_outlined,
            color: AppColors.logoAccent,
            size: AppSizes.heroIcon,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LandingContent.foundersTitle,
                  style: textTheme.titleLarge?.copyWith(
                    color: AppColors.founderTitle,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  LandingContent.foundersBody,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.founderText,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Dúvidas ─────────────────────────────────────────────────────────────────

class LandingFaqSection extends StatelessWidget {
  const LandingFaqSection({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final wide = landingIsWide(context);
    final items = [
      for (final item in LandingContent.faq)
        LandingCard(
          padding: EdgeInsets.zero,
          child: Theme(
            // Sem as linhas que o ExpansionTile põe por cima e por baixo.
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xxs,
              ),
              childrenPadding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                0,
                AppSpacing.md,
                AppSpacing.md,
              ),
              expandedAlignment: Alignment.centerLeft,
              iconColor: AppColors.primary,
              collapsedIconColor: AppColors.textSecondary,
              shape: const RoundedRectangleBorder(),
              collapsedShape: const RoundedRectangleBorder(),
              title: Text(
                item.question,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              children: [
                Text(
                  item.answer,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
    ];

    Widget column(List<Widget> list) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < list.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              list[i],
            ],
          ],
        );

    final half = (items.length / 2).ceil();
    return LandingSection(
      background: AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LandingTitle(lead: LandingContent.faqTitle),
          const SizedBox(height: AppSpacing.lg),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: column(items.sublist(0, half))),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: column(items.sublist(half))),
              ],
            )
          else
            column(items),
        ],
      ),
    );
  }
}

// ── Contactos ───────────────────────────────────────────────────────────────

class LandingContactSection extends StatelessWidget {
  const LandingContactSection({
    super.key,
    required this.whatsApp,
    required this.email,
    required this.responseTime,
    required this.onWhatsApp,
    required this.onEmail,
  });

  final String whatsApp;
  final String email;
  final String responseTime;
  final VoidCallback onWhatsApp;
  final VoidCallback onEmail;

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    final cards = [
      _ContactCard(
        icon: appWhatsAppIcon,
        iconColor: AppColors.whatsapp,
        title: 'WhatsApp',
        value: whatsApp,
        action: AppWhatsAppButton(onPressed: onWhatsApp),
      ),
      _ContactCard(
        icon: Icons.mail_outline_rounded,
        iconColor: AppColors.primary,
        title: 'Email',
        value: email,
        action: LandingOutlinedButton(
          label: 'Escrever email',
          icon: Icons.edit_outlined,
          onPressed: onEmail,
        ),
      ),
    ];
    return LandingSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LandingTitle(lead: LandingContent.contactTitle),
          const SizedBox(height: AppSpacing.sm),
          LandingBody('${LandingContent.contactBody} $responseTime.'),
          const SizedBox(height: AppSpacing.lg),
          LandingGrid(
            columns: wide ? 2 : 1,
            spacing: AppSpacing.sm,
            children: cards,
          ),
        ],
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.action,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LandingCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: AppSizes.heroIcon),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SelectableText(
                      value,
                      style: textTheme.titleLarge?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          action,
        ],
      ),
    );
  }
}
