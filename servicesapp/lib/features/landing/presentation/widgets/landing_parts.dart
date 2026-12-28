import 'package:flutter/material.dart';

import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Peças partilhadas pelas secções da página de entrada (`/`).

/// `true` no PC e no tablet deitado: várias colunas.
bool landingIsWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= AppBreakpoints.expanded;

/// Faixa da largura toda (com [background]) e conteúdo centrado até
/// [AppBreakpoints.landingMaxWidth].
class LandingSection extends StatelessWidget {
  const LandingSection({
    super.key,
    required this.child,
    this.background,
    this.top,
    this.bottom,
  });

  final Widget child;
  final Color? background;
  final double? top;
  final double? bottom;

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    final gap =
        wide ? AppSizes.landingSectionGap : AppSizes.landingSectionCompactGap;
    return ColoredBox(
      color: background ?? Colors.transparent,
      child: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppBreakpoints.landingMaxWidth),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              wide ? AppSpacing.xl : AppSpacing.lg,
              top ?? gap,
              wide ? AppSpacing.xl : AppSpacing.lg,
              bottom ?? gap,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Etiqueta pequena em maiúsculas por cima de um título.
class LandingEyebrow extends StatelessWidget {
  const LandingEyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: color ?? AppColors.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: AppTypography.landingEyebrowSpacing,
          ),
    );
  }
}

/// Título de secção, com uma parte final opcional noutra cor.
class LandingTitle extends StatelessWidget {
  const LandingTitle({
    super.key,
    required this.lead,
    this.accent,
    this.color = AppColors.textPrimary,
    this.accentColor = AppColors.primary,
    this.hero = false,
    this.textAlign = TextAlign.start,
  });

  final String lead;
  final String? accent;
  final Color color;
  final Color accentColor;
  final bool hero;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final wide = landingIsWide(context);
    final size = hero
        ? (wide
            ? AppTypography.landingHeroSize
            : AppTypography.landingHeroCompactSize)
        : (wide
            ? AppTypography.landingSectionSize
            : AppTypography.landingSectionCompactSize);
    final style = Theme.of(context).textTheme.displaySmall?.copyWith(
          fontSize: size,
          height: 1.1,
          letterSpacing: -0.9,
          color: color,
        );
    return Text.rich(
      TextSpan(
        text: lead,
        children: [
          if (accent != null)
            TextSpan(text: accent, style: TextStyle(color: accentColor)),
        ],
      ),
      style: style,
      textAlign: textAlign,
    );
  }
}

/// Texto corrido de uma secção, com largura de leitura confortável.
class LandingBody extends StatelessWidget {
  const LandingBody(
    this.text, {
    super.key,
    this.color = AppColors.textSecondary,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final Color color;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSizes.landingTextMaxWidth),
      child: Text(
        text,
        textAlign: textAlign,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
      ),
    );
  }
}

/// Grelha de cartões com a mesma altura em cada linha. [columns] muda com a
/// largura (por exemplo 4 no PC, 2 no telemóvel).
class LandingGrid extends StatelessWidget {
  const LandingGrid({
    super.key,
    required this.columns,
    required this.children,
    this.spacing = AppSpacing.md,
  });

  final int columns;
  final List<Widget> children;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var start = 0; start < children.length; start += columns) {
      final cells = <Widget>[];
      for (var i = 0; i < columns; i++) {
        if (i > 0) cells.add(SizedBox(width: spacing));
        final index = start + i;
        cells.add(
          Expanded(
            child: index < children.length
                ? children[index]
                : const SizedBox.shrink(),
          ),
        );
      }
      if (rows.isNotEmpty) rows.add(SizedBox(height: spacing));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: cells,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// Cartão branco com contorno suave, o mesmo dos cartões da app.
class LandingCard extends StatelessWidget {
  const LandingCard({
    super.key,
    required this.child,
    this.color = AppColors.surface,
    this.borderColor = AppColors.divider,
    this.padding = const EdgeInsets.all(AppSpacing.s20),
  });

  final Widget child;
  final Color color;
  final Color borderColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: borderColor),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Ícone num quadrado verde suave.
class LandingIconBox extends StatelessWidget {
  const LandingIconBox(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSizes.landingFeatureIconBox,
      height: AppSizes.landingFeatureIconBox,
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Icon(icon, color: AppColors.primary, size: AppSizes.rowIcon),
    );
  }
}

/// Captura da app num telemóvel (fundo transparente), de `assets/landing/`.
class LandingPhone extends StatelessWidget {
  const LandingPhone({
    super.key,
    required this.asset,
    required this.semanticLabel,
    this.width,
  });

  final String asset;
  final String semanticLabel;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final w = width ??
        (landingIsWide(context)
            ? AppSizes.landingPhoneWidth
            : AppSizes.landingPhoneCompactWidth);
    return Image.asset(
      'assets/landing/$asset.webp',
      width: w,
      height: w * 2,
      fit: BoxFit.contain,
      semanticLabel: semanticLabel,
      // Mais leve na memória: a captura nunca aparece maior do que isto.
      cacheWidth: (w * MediaQuery.devicePixelRatioOf(context)).round(),
    );
  }
}

/// Dois telemóveis sobrepostos: [back] atrás, mais pequeno e descido.
class LandingPhonePair extends StatelessWidget {
  const LandingPhonePair({
    super.key,
    required this.front,
    required this.back,
    required this.frontLabel,
    required this.backLabel,
  });

  final String front;
  final String back;
  final String frontLabel;
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    final w = landingIsWide(context)
        ? AppSizes.landingPhoneWidth
        : AppSizes.landingPhoneCompactWidth;
    final backWidth = w * 0.86;
    final offset = AppSizes.landingHeroPhoneBackOffset;
    return SizedBox(
      width: w + backWidth * 0.62,
      height: w * 2 + offset * 0.4,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: offset,
            child: Opacity(
              opacity: 0.94,
              child: LandingPhone(
                asset: back,
                semanticLabel: backLabel,
                width: backWidth,
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: LandingPhone(
              asset: front,
              semanticLabel: frontLabel,
              width: w,
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão cheio (verde, ou branco sobre fundo verde com [inverted]).
class LandingFilledButton extends StatelessWidget {
  const LandingFilledButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.inverted = false,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final bool inverted;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: inverted ? AppColors.surface : AppColors.primary,
      foregroundColor: inverted ? AppColors.primary : AppColors.surface,
      minimumSize: const Size(0, AppSizes.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      textStyle: Theme.of(context)
          .textTheme
          .titleMedium
          ?.copyWith(fontWeight: FontWeight.w700),
    );
    if (icon == null) {
      return FilledButton(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon, size: AppSizes.emphasisIcon),
      label: Text(label),
    );
  }
}

/// Botão com contorno (verde, ou branco sobre fundo verde com [inverted]).
class LandingOutlinedButton extends StatelessWidget {
  const LandingOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.inverted = false,
    this.icon,
  });

  final String label;
  final VoidCallback onPressed;
  final bool inverted;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = inverted ? AppColors.surface : AppColors.primary;
    final style = OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(
        color: inverted ? AppColors.onPrimaryMuted : AppColors.primary,
      ),
      minimumSize: const Size(0, AppSizes.buttonHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      textStyle: Theme.of(context)
          .textTheme
          .titleMedium
          ?.copyWith(fontWeight: FontWeight.w700),
    );
    if (icon == null) {
      return OutlinedButton(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon, size: AppSizes.emphasisIcon),
      label: Text(label),
    );
  }
}
