import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'google_id_token_auth.dart';
import '../../../core/constants/enums.dart';
import '../../../core/constants/password_policy.dart';
import '../../../core/utils/error_utils.dart';
import '../../../core/utils/app_log.dart';
import 'account_status.dart';

/// Tags internas em [AuthException.code] usadas pelos 3 métodos de
/// recuperação de senha abaixo — não são códigos do Supabase, servem só
/// para `PasswordResetController` decidir que ecrã mostrar (inline vs.
/// `AppSystemStateScreen`) sem ter de re-analisar uma mensagem já traduzida.
abstract final class PasswordResetErrorCode {
  static const network = 'app_network_error';
  static const invalidCode = 'app_invalid_code';
  static const unexpected = 'app_unexpected_error';
}

/// Foto do Google em tamanho maior: o URL que o Google dá termina em
/// `=s96-c` (96 px), demasiado pequeno para o avatar do perfil.
@visibleForTesting
String socialAvatarSourceUrl(String url) =>
    url.replaceFirst(RegExp(r'=s\d+-c$'), '=s400-c');

class AuthRepository {
  final SupabaseClient _client;
  AuthRepository(this._client);

  User? get currentUser => _client.auth.currentUser;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Devolve `true` quando o Supabase tem "Confirm email" ligado: o registo
  /// não abre sessão e o utilizador tem de escrever o código que recebeu
  /// por email (`verifySignupCode`) antes de escolher o papel.
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName, 'phone': phone},
    );
    return response.session == null;
  }

  Future<void> createProfile({
    required String userId,
    required String fullName,
    required String phone,
    required UserRole role,
    String? avatarUrl,
  }) async {
    await _client.from('profiles').upsert({
      'id': userId,
      'full_name': fullName,
      'phone': phone,
      'role': role.value,
      'avatar_url': ?avatarUrl,
    });
  }

  // ── Login com Google / Facebook (OAuth do Supabase) ───────────────────
  //
  // Um só caminho para os dois e para todas as plataformas: o Supabase
  // abre a página do Google/Facebook (no browser, na web na própria aba)
  // e devolve a sessão por redirect. A sessão chega por
  // `onAuthStateChange` e o router trata do resto: conta nova sem perfil
  // vai para /choose-role, conta existente para o início do papel.
  // Configuração (Google Cloud, app do Facebook, Supabase): docs/SETUP.md.

  /// Deep link de volta nas apps Android/iOS. Tem de estar nos "Redirect
  /// URLs" do Supabase e registado no AndroidManifest e no Info.plist.
  static const nativeOAuthCallback = 'pt.projardim.app://login-callback';

  /// Abre o login do [provider]. Na web, [returnTo] (destino guardado em
  /// `?from=`) volta no redirect; nas apps o deep link não o leva.
  Future<void> signInWithSocial(
    OAuthProvider provider, {
    String? returnTo,
  }) async {
    // Android com o ID web configurado: folha nativa da Google, sem browser
    // nem endereço do Supabase à vista (ver GoogleIdTokenAuth).
    if (provider == OAuthProvider.google &&
        !kIsWeb &&
        GoogleIdTokenAuth.enabled) {
      final idToken = await GoogleIdTokenAuth.pickAccountIdToken();
      if (idToken == null) return;
      await signInWithGoogleIdToken(idToken);
      return;
    }
    final String redirectTo;
    if (kIsWeb) {
      final query = returnTo == null || returnTo.isEmpty
          ? ''
          : '?from=${Uri.encodeComponent(returnTo)}';
      redirectTo = '${Uri.base.origin}/$query';
    } else {
      redirectTo = nativeOAuthCallback;
    }
    await _client.auth.signInWithOAuth(
      provider,
      redirectTo: redirectTo,
      // Facebook: o email não vem sem pedir explicitamente.
      scopes: provider == OAuthProvider.facebook
          ? 'email public_profile'
          : null,
    );
  }

  /// Entra no Supabase com o ID token que a Google deu à app (folha nativa
  /// no Android, botão da Google na web). A sessão chega por
  /// `onAuthStateChange` e o router decide o destino, como no login por
  /// browser.
  Future<void> signInWithGoogleIdToken(String idToken) async {
    await _client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
    );
  }

  /// Copia a foto da conta Google/Facebook para o Storage do projeto
  /// (`avatars/<id>.jpg`), porque a app só mostra fotos do próprio Storage
  /// (`StorageUrls`). Melhor esforço: devolve `null` se falhar (rede, CORS
  /// na web, ficheiro estranho) e a pessoa fica sem foto, como no registo
  /// por email; pode pôr uma depois em Editar perfil.
  Future<String?> importSocialAvatar(String userId, String sourceUrl) async {
    try {
      final uri = Uri.tryParse(socialAvatarSourceUrl(sourceUrl));
      if (uri == null || uri.scheme != 'https') return null;
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final contentType = response.headers['content-type'] ?? '';
      final bytes = response.bodyBytes;
      if (!contentType.startsWith('image/') ||
          bytes.isEmpty ||
          bytes.length > _maxSocialAvatarBytes) {
        return null;
      }
      final path = '$userId.jpg';
      final bucket = _client.storage.from('avatars');
      await bucket.uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(upsert: true, contentType: contentType),
      );
      final url = bucket.getPublicUrl(path);
      return '$url?v=${DateTime.now().millisecondsSinceEpoch}';
    } catch (e) {
      appLog('importSocialAvatar falhou: $e');
      return null;
    }
  }

  static const _maxSocialAvatarBytes = 5 * 1024 * 1024;

  Future<({String fullName, String phone})?> fetchNameAndPhone(
      String userId) async {
    final data = await _client
        .from('profiles')
        .select('full_name, phone')
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return (
      fullName: data['full_name'] as String,
      phone: data['phone'] as String? ?? '',
    );
  }

  /// Foto já guardada no perfil (por exemplo a da conta Google, copiada em
  /// "Escolher papel"); `null` sem foto.
  Future<String?> fetchAvatarUrl(String userId) async {
    final data = await _client
        .from('profiles')
        .select('avatar_url')
        .eq('id', userId)
        .maybeSingle();
    final url = data?['avatar_url'] as String?;
    return (url == null || url.isEmpty) ? null : url;
  }

  Future<UserRole?> fetchUserRole(String userId) async {
    final data = await _client
        .from('profiles')
        .select('role')
        .eq('id', userId)
        .maybeSingle();
    if (data == null) return null;
    return UserRole.fromString(data['role'] as String);
  }

  /// Suspensão e encerramento marcado da própria conta (0080). Antes de a
  /// 0080 estar aplicada a função não existe: conta como ativa, para a app
  /// nunca ficar presa por causa disso.
  Future<MyAccountStatus> fetchMyAccountStatus() async {
    try {
      final data = await _client.rpc('get_my_account_status');
      if (data is Map) {
        return MyAccountStatus.fromJson(data.cast<String, dynamic>());
      }
      return MyAccountStatus.active;
    } on PostgrestException catch (e) {
      if (e.code == 'PGRST202' || e.code == '42883') {
        return MyAccountStatus.active;
      }
      rethrow;
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Eliminar a própria conta, em três passos:
  /// 1. `check_can_delete_my_account` (migration 0066) recusa, com mensagem
  ///    em português, se houver trabalho em curso;
  /// 2. apaga os ficheiros do próprio no Storage (o Supabase não deixa
  ///    fazê-lo por SQL);
  /// 3. `delete_my_account` (0049, revista na 0066) apaga os dados
  ///    pessoais, bloqueia o email 90 dias e o login.
  /// Sem a 0066 aplicada salta os passos 1 e 2, como antes. A identidade
  /// vem sempre de `auth.uid()`. Depois chamar [signOutLocally].
  Future<void> deleteMyAccount() async {
    var canEraseFiles = true;
    try {
      await _client.rpc('check_can_delete_my_account');
    } on PostgrestException catch (e) {
      if (e.code != 'PGRST202') rethrow;
      canEraseFiles = false;
    }
    if (canEraseFiles) await _deleteMyStorageFiles();
    await _client.rpc('delete_my_account');
  }

  /// `avatars/<id>.jpg` e tudo em `job-photos/<id>/<job>/` (fotos dos
  /// pedidos e de antes/depois). Melhor esforço: um ficheiro que falhe não
  /// impede a eliminação da conta.
  Future<void> _deleteMyStorageFiles() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      await _client.storage.from('avatars').remove(['$userId.jpg']);
    } catch (e) {
      appLog('apagar avatar falhou: $e');
    }
    try {
      final jobPhotos = _client.storage.from('job-photos');
      final paths = <String>[];
      // Na listagem, as pastas vêm sem id.
      const all = SearchOptions(limit: 1000);
      for (final job in await jobPhotos.list(path: userId, searchOptions: all)) {
        if (job.id != null) {
          paths.add('$userId/${job.name}');
          continue;
        }
        final files = await jobPhotos.list(
          path: '$userId/${job.name}',
          searchOptions: all,
        );
        paths.addAll(files.map((f) => '$userId/${job.name}/${f.name}'));
      }
      if (paths.isNotEmpty) await jobPhotos.remove(paths);
    } catch (e) {
      appLog('apagar fotos falhou: $e');
    }
  }

  /// Fecha a sessão só neste dispositivo, sem pedir nada ao servidor. Usado
  /// depois de eliminar a conta: o login já está bloqueado e um logout
  /// global podia falhar e deixar a app presa numa sessão morta.
  Future<void> signOutLocally() async {
    await _client.auth.signOut(scope: SignOutScope.local);
  }

  // ── Recuperação de senha ───────────────────────────────────────────────
  //
  // As 3 chamadas usam a API real do Supabase para reset por OTP (não
  // signInWithOtp — esse é para login, não recuperação):
  //   1. resetPasswordForEmail — pede o envio do código.
  //   2. verifyOTP(type: OtpType.recovery) — troca o código por uma sessão
  //      de recuperação temporária (NÃO OtpType.email, que é para outro
  //      fluxo e não abre a sessão que updateUser precisa).
  //   3. updateUser — só funciona enquanto essa sessão de recuperação
  //      estiver ativa.

  Future<void> requestPasswordReset(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
    } catch (e) {
      _throwClassified(e);
    }
  }

  /// Devolve `true` quando abriu mesmo uma sessão de recuperação real (via
  /// `verifyOTP`) — só nesse caso `updatePassword` vai ter efeito.
  ///
  /// Devolve `false` apenas no bypass de desenvolvimento (ver bloco
  /// `kDebugMode` abaixo); nunca acontece em release, porque `kDebugMode`
  /// é sempre `false` num build de release.
  Future<bool> verifyPasswordResetOtp(String email, String code) async {
    try {
      await _client.auth.verifyOTP(
        email: email,
        token: code,
        type: OtpType.recovery,
      );
      return true;
    } catch (e) {
      // O bypass só entra em jogo depois de o código REAL já ter falhado —
      // se o dev colar o código verdadeiro recebido por email, verifica-se
      // a sério e updatePassword funciona normalmente. Isto só cobre testar
      // o fluxo visual sem ir ao email/inbox de dev.
      if (kDebugMode && RegExp(r'^\d{6}$').hasMatch(code)) {
        appLog(
          '[DEV BYPASS] verifyPasswordResetOtp: código real rejeitado '
          '($e) — a simular sucesso em modo debug. Sem sessão de '
          'recuperação real, updatePassword NÃO vai alterar a senha.',
        );
        return false;
      }
      _throwClassified(e);
    }
  }

  /// `true` quando a conta tem a app autenticadora (2FA, hoje só a conta
  /// de admin, migration 0060) e a sessão de recuperação ainda é aal1. O
  /// Supabase recusa mudar a senha nesse caso (`insufficient_aal`) até a
  /// sessão subir a aal2 com um código da app autenticadora.
  bool recoveryNeedsMfaCode() {
    final aal = _client.auth.mfa.getAuthenticatorAssuranceLevel();
    return aal.currentLevel == AuthenticatorAssuranceLevels.aal1 &&
        aal.nextLevel == AuthenticatorAssuranceLevels.aal2;
  }

  /// [mfaCode] é o código de 6 dígitos da app autenticadora, só para
  /// contas com 2FA (ver [recoveryNeedsMfaCode]).
  Future<void> updatePassword(String newPassword, {String? mfaCode}) async {
    try {
      if (mfaCode != null) {
        final factors = await _client.auth.mfa.listFactors();
        final factor = factors.totp.firstOrNull;
        if (factor != null) {
          await _client.auth.mfa.challengeAndVerify(
            factorId: factor.id,
            code: mfaCode.trim(),
          );
        }
      }
      await _client.auth.updateUser(UserAttributes(password: newPassword));
    } catch (e) {
      final code = e is AuthException ? e.code : null;
      if (code == 'mfa_verification_failed' ||
          code == 'mfa_challenge_expired') {
        throw AuthException(
          'Código da app autenticadora errado ou fora de prazo. '
          'Use o código seguinte.',
          code: PasswordResetErrorCode.unexpected,
        );
      }
      if (code == 'insufficient_aal') {
        throw AuthException(
          'Esta conta tem verificação em dois passos. Escreva o código '
          'da app autenticadora.',
          code: PasswordResetErrorCode.unexpected,
        );
      }
      _throwClassified(e);
    }
  }

  // ── Confirmação de email por código (funciona com "Confirm email" ligado
  // ou desligado no Supabase, ver docs/SETUP.md) ─────────────────────────
  //
  // Reutiliza o mesmo `_throwClassified` do fluxo de recuperação — a
  // classificação (rede / código inválido-expirado / inesperado) não é
  // específica de nenhum dos dois fluxos.

  Future<void> resendSignupConfirmation(String email) async {
    try {
      await _client.auth.resend(type: OtpType.signup, email: email);
    } catch (e) {
      _throwClassified(e);
    }
  }

  /// Confirma o registo com o código de 6 dígitos do email "Confirm
  /// signup" (template com `{{ .Token }}`, ver docs/SETUP.md). Abre a sessão.
  Future<void> verifySignupCode({
    required String email,
    required String code,
  }) async {
    try {
      await _client.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: code,
      );
    } catch (e) {
      _throwClassified(e);
    }
  }

  /// Classifica o erro e relança sempre um [AuthException] com mensagem em
  /// português e `code` de uma das 3 tags de [PasswordResetErrorCode].
  ///
  /// A deteção de rede (`isNetworkError`, core/utils/error_utils.dart) é a
  /// mesma usada por `friendlyError` no resto da app — cobre o sinal fiável
  /// do gotrue (`AuthRetryableFetchException` sem `statusCode`, lançado só
  /// quando nem chegou a obter resposta HTTP) e cai para texto como
  /// fallback para as restantes exceções.
  Never _throwClassified(Object e) {
    if (isNetworkError(e)) {
      throw AuthException(
        'Sem ligação à internet. Verifique a sua ligação e tente novamente.',
        code: PasswordResetErrorCode.network,
      );
    }

    final code = e is AuthException ? e.code : null;
    if (code == 'otp_expired' || code == 'otp_disabled') {
      throw AuthException(
        'Código inválido ou expirado. Verifique e tente novamente.',
        code: PasswordResetErrorCode.invalidCode,
      );
    }
    if (code == 'same_password') {
      throw AuthException(
        'A nova password deve ser diferente da anterior.',
        code: PasswordResetErrorCode.unexpected,
      );
    }
    if (code == 'weak_password') {
      throw AuthException(weakPasswordMessage, code: PasswordResetErrorCode.unexpected);
    }
    if (code == 'over_request_rate_limit' || code == 'over_email_send_rate_limit') {
      throw AuthException(
        'Demasiadas tentativas. Aguarde alguns minutos e tente novamente.',
        code: PasswordResetErrorCode.unexpected,
      );
    }

    // Backstop para exceções sem `code` estruturado.
    final msg = e.toString().toLowerCase();
    if (msg.contains('expired') || (msg.contains('invalid') && msg.contains('token'))) {
      throw AuthException(
        'Código inválido ou expirado. Verifique e tente novamente.',
        code: PasswordResetErrorCode.invalidCode,
      );
    }

    throw AuthException(
      'Ocorreu um erro. Tente novamente.',
      code: PasswordResetErrorCode.unexpected,
    );
  }
}
