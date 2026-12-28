import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion_tokens.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_motion.dart';
import '../domain/landing_content.dart';
import 'widgets/landing_parts.dart';
import 'widgets/landing_sections.dart';

/// Dados da página de entrada que vêm de fora (configuração do build).
class LandingViewData {
  const LandingViewData({
    required this.whatsApp,
    required this.email,
    required this.responseTime,
    required this.year,
  });

  final String whatsApp;
  final String email;
  final String responseTime;
  final int year;
}

/// Página de entrada pública (`/`): apresentação da ProJardim antes do
/// login, na web e nas apps. Vista pura: só [data] e callbacks.
class LandingView extends StatefulWidget {
  const LandingView({
    super.key,
    required this.data,
    required this.onLogin,
    required this.onSignup,
    required this.onWhatsApp,
    required this.onEmail,
    required this.onTerms,
    required this.onPrivacy,
    required this.onComplaintsBook,
  });

  final LandingViewData data;
  final VoidCallback onLogin;
  final VoidCallback onSignup;
  final VoidCallback onWhatsApp;
  final VoidCallback onEmail;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final VoidCallback onComplaintsBook;

  @override
  State<LandingView> createState() => _LandingViewState();
}

class _LandingViewState extends State<LandingView> {
  var _audience = LandingAudience.client;

  final _howKey = GlobalKey();
  final _workersKey = GlobalKey();
  final _plansKey = GlobalKey();
  final _faqKey = GlobalKey();
  final _contactKey = GlobalKey();

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    Scrollable.ensureVisible(
      target,
      duration: reduce ? Duration.zero : AppMotionDuration.sheet,
      curve: AppMotionCurve.standard,
    );
  }

  @override
  Widget build(BuildContext context) {
    final anchors = [
      _Anchor('Como funciona', () => _scrollTo(_howKey)),
      _Anchor('Profissionais', () => _scrollTo(_workersKey)),
      _Anchor('Planos', () => _scrollTo(_plansKey)),
      _Anchor('Dúvidas', () => _scrollTo(_faqKey)),
      _Anchor('Contactos', () => _scrollTo(_contactKey)),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Ícones da barra de estado brancos sobre o verde do topo.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Hero(
                anchors: anchors,
                onLogin: widget.onLogin,
                onSignup: widget.onSignup,
              ),
              const LandingStatsSection(),
              const LandingAreasSection(),
              KeyedSubtree(
                key: _howKey,
                child: LandingHowSection(
                  audience: _audience,
                  onAudienceChanged: (value) =>
                      setState(() => _audience = value),
                ),
              ),
              KeyedSubtree(
                key: _workersKey,
                child: LandingWorkersSection(onSignup: widget.onSignup),
              ),
              KeyedSubtree(
                key: _plansKey,
                child: LandingPlansSection(onContact: widget.onWhatsApp),
              ),
              KeyedSubtree(key: _faqKey, child: const LandingFaqSection()),
              KeyedSubtree(
                key: _contactKey,
                child: LandingContactSection(
                  whatsApp: widget.data.whatsApp,
                  email: widget.data.email,
                  responseTime: widget.data.responseTime,
                  onWhatsApp: widget.onWhatsApp,
                  onEmail: widget.onEmail,
                ),
              ),
              _FinalCall(onLogin: widget.onLogin, onSignup: widget.onSignup),
              _Footer(
                year: widget.data.year,
                onTerms: widget.onTerms,
                onPrivacy: widget.onPrivacy,
                onComplaintsBook: widget.onComplaintsBook,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Anchor {
  const _Anchor(this.label, this.onPressed);
  final String label;
  final VoidCallback onPressed;
}

// ── Topo verde: barra, título, botões e telemóveis ──────────────────────────

class _Hero extends StatelessWidget {
  const _Hero({
    required this.anchors,
    required this.onLogin,
    required this.onSignup,
  });

  final List<_Anchor> anchors;
  final VoidCallback onLogin;
  final VoidCallback onSignup;

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    final textTheme = Theme.of(context).textTheme;

    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppStaggeredEntrance(
          index: 0,
          child: LandingEyebrow(
            LandingContent.heroEyebrow,
            color: AppColors.logoAccent,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const AppStaggeredEntrance(
          index: 1,
          child: LandingTitle(
            lead: LandingContent.heroTitleLead,
            accent: LandingContent.heroTitleAccent,
            color: AppColors.surface,
            accentColor: AppColors.logoAccent,
            hero: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const AppStaggeredEntrance(
          index: 2,
          child: LandingBody(
            LandingContent.heroBody,
            color: AppColors.onPrimaryMuted,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppStaggeredEntrance(
          index: 3,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              LandingFilledButton(
                label: 'Pedir propostas',
                inverted: true,
                onPressed: onSignup,
              ),
              LandingOutlinedButton(
                label: 'Sou Profissional',
                inverted: true,
                onPressed: onSignup,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppStaggeredEntrance(
          index: 4,
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              for (final check in LandingContent.heroChecks)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_rounded,
                      size: AppSizes.inlineIcon,
                      color: AppColors.logoAccent,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Flexible(
                      child: Text(
                        check,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.surface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );

    const phones = AppStaggeredEntrance(
      index: 5,
      child: LandingPhonePair(
        front: 'c-propostas',
        back: 'c-inicio',
        frontLabel: 'Ecrã da app: propostas recebidas, com preços e avaliações',
        backLabel: 'Ecrã da app: início do cliente',
      ),
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryPressed],
        ),
      ),
      child: Stack(
        children: [
          // Círculo de luz por trás, como nas publicações do Instagram.
          Positioned(
            right: -AppSizes.landingHeroGlow / 3,
            top: -AppSizes.landingHeroGlow / 4,
            child: Container(
              width: AppSizes.landingHeroGlow,
              height: AppSizes.landingHeroGlow,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surface.withValues(alpha: 0.06),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: LandingSection(
              top: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TopBar(
                    anchors: wide ? anchors : const [],
                    onLogin: onLogin,
                    onSignup: wide ? onSignup : null,
                  ),
                  SizedBox(height: wide ? AppSpacing.xl : AppSpacing.md),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: copy),
                        const SizedBox(width: AppSpacing.xl),
                        phones,
                      ],
                    )
                  else ...[
                    copy,
                    const SizedBox(height: AppSpacing.xl),
                    const Center(child: phones),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.anchors,
    required this.onLogin,
    required this.onSignup,
  });

  final List<_Anchor> anchors;
  final VoidCallback onLogin;
  final VoidCallback? onSignup;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final linkStyle = TextButton.styleFrom(
      foregroundColor: AppColors.surface,
      textStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
    );
    return SizedBox(
      height: AppSizes.landingTopBarHeight,
      child: Row(
        children: [
          Container(
            width: AppSizes.authBrandBadge * 0.7,
            height: AppSizes.authBrandBadge * 0.7,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.input),
            ),
            child: const Icon(
              Icons.eco_outlined,
              color: AppColors.primary,
              size: AppSizes.emphasisIcon,
            ),
          ),
          const SizedBox(width: AppSpacing.s10),
          Flexible(
            child: Text(
              'ProJardim',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleLarge?.copyWith(
                color: AppColors.surface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Os atalhos encolhem antes de empurrar "Entrar" para fora.
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final anchor in anchors)
                      TextButton(
                        onPressed: anchor.onPressed,
                        style: linkStyle,
                        child: Text(anchor.label),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (anchors.isNotEmpty) const SizedBox(width: AppSpacing.sm),
          TextButton(
            onPressed: onLogin,
            style: linkStyle,
            child: const Text('Entrar'),
          ),
          if (onSignup != null) ...[
            const SizedBox(width: AppSpacing.xs),
            FilledButton(
              onPressed: onSignup,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.input),
                ),
                textStyle: textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              child: const Text('Criar conta'),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Chamada final e rodapé ──────────────────────────────────────────────────

class _FinalCall extends StatelessWidget {
  const _FinalCall({required this.onLogin, required this.onSignup});

  final VoidCallback onLogin;
  final VoidCallback onSignup;

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    return LandingSection(
      background: AppColors.primary,
      child: Column(
        crossAxisAlignment:
            wide ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          LandingTitle(
            lead: LandingContent.finalTitle,
            color: AppColors.surface,
            textAlign: wide ? TextAlign.center : TextAlign.start,
          ),
          const SizedBox(height: AppSpacing.sm),
          LandingBody(
            LandingContent.finalBody,
            color: AppColors.onPrimaryMuted,
            textAlign: wide ? TextAlign.center : TextAlign.start,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: wide ? WrapAlignment.center : WrapAlignment.start,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              LandingFilledButton(
                label: 'Criar conta',
                inverted: true,
                onPressed: onSignup,
              ),
              LandingOutlinedButton(
                label: 'Já tenho conta',
                inverted: true,
                onPressed: onLogin,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.year,
    required this.onTerms,
    required this.onPrivacy,
    required this.onComplaintsBook,
  });

  final int year;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final VoidCallback onComplaintsBook;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final linkStyle = TextButton.styleFrom(
      foregroundColor: AppColors.textSecondary,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      textStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
    );
    return SafeArea(
      top: false,
      child: LandingSection(
        top: AppSpacing.lg,
        bottom: AppSpacing.lg,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              '© $year ProJardim',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Wrap(
              spacing: AppSpacing.xxs,
              children: [
                TextButton(
                  onPressed: onTerms,
                  style: linkStyle,
                  child: const Text('Termos de utilização'),
                ),
                TextButton(
                  onPressed: onPrivacy,
                  style: linkStyle,
                  child: const Text('Política de Privacidade'),
                ),
                TextButton(
                  onPressed: onComplaintsBook,
                  style: linkStyle,
                  child: const Text('Livro de Reclamações'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
