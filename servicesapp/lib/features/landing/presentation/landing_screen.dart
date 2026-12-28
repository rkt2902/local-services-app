import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_links.dart';
import '../../../core/router/route_guard.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/widgets/app_legal_links.dart';
import '../../../core/widgets/app_toast.dart';
import 'landing_view.dart';

/// Rota `/`: página de entrada de quem ainda não entrou (web e apps). Quem
/// já tem sessão nunca a vê (o router manda para o início do papel).
///
/// Substitui os 3 slides do onboarding: a página já explica tudo, e na web
/// quem chega por um flyer ou pelo Instagram cai logo no conteúdo.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Destino guardado pelo router (rota privada aberta sem sessão): segue
    // para o login, que volta para lá depois de entrar.
    final returnTo =
        GoRouterState.of(context).uri.queryParameters[returnToParam];
    final loginPath = returnTo == null || returnTo.isEmpty
        ? '/login'
        : '/login?$returnToParam=${Uri.encodeComponent(returnTo)}';

    Future<void> openExternal(Uri uri, String failure) async {
      final toast = AppToast.of(context);
      var opened = false;
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        opened = false;
      }
      if (!opened) toast.error(failure);
    }

    return LandingView(
      data: LandingViewData(
        whatsApp: AppLinks.supportWhatsApp,
        email: AppLinks.supportEmail,
        responseTime: AppLinks.supportResponseTime,
        year: DateTime.now().year,
      ),
      onLogin: () => context.push(loginPath),
      onSignup: () => context.push('/signup'),
      onWhatsApp: () => openWhatsAppOrWarn(context, AppLinks.supportWhatsApp),
      onEmail: () => openExternal(
        Uri.parse(
          'mailto:${AppLinks.supportEmail}'
          '?subject=${Uri.encodeComponent('Informações ProJardim')}',
        ),
        'Não encontrámos uma app de email. Escreva para '
        '${AppLinks.supportEmail}.',
      ),
      onTerms: () => openTermsOfUse(context),
      onPrivacy: () => openPrivacyPolicy(context),
      onComplaintsBook: () => openExternal(
        Uri.parse(AppLinks.complaintsBookUrl),
        'Não foi possível abrir a página.',
      ),
    );
  }
}
