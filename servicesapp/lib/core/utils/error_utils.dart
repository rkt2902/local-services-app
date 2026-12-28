import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/password_policy.dart';

/// Deteção de falha de rede — fiável para o Supabase Auth via tipo
/// (`AuthRetryableFetchException` com `statusCode == null`; o gotrue só o
/// lança assim quando nem chega a obter resposta HTTP, ver `fetch.dart
/// _handleError`), com correspondência de texto como fallback para as
/// restantes exceções (Postgrest, sockets do Dart, etc.), onde não há um
/// tipo estruturado a verificar.
bool isNetworkError(Object e) {
  if (e is AuthRetryableFetchException && e.statusCode == null) return true;
  final msg = e.toString().toLowerCase();
  return msg.contains('network') ||
      msg.contains('socket') ||
      msg.contains('failed host lookup') ||
      msg.contains('connection refused') ||
      msg.contains('timeout') ||
      // Web: o browser só diz que o pedido não saiu (sem SocketException).
      msg.contains('failed to fetch') ||
      msg.contains('xmlhttprequest error');
}

/// Registo com um email de uma conta eliminada há menos de 90 dias
/// (migration 0066).
const recentlyDeletedEmailMessage =
    'Este email pertenceu a uma conta eliminada há pouco tempo e só pode '
    'voltar a ser usado 90 dias depois da eliminação.';

/// Mensagem de [friendlyError] quando nenhum caso conhecido corresponde.
const unexpectedErrorMessage = 'Ocorreu um erro inesperado. Tente novamente.';

/// Ponto único de mapeamento de exceções para mensagens em português.
/// Cobre os casos genéricos da app e os de autenticação — antes
/// duplicados/divergentes entre esta função e `AuthController._mapError`
/// (ver decisions_log.md).
String friendlyError(Object e) {
  if (isNetworkError(e)) {
    return 'Sem ligação à internet. Verifique a sua ligação e tente novamente.';
  }

  final msg = e.toString().toLowerCase();

  // Autenticação (antes em AuthController._mapError)
  if (msg.contains('invalid login')) return 'Email ou password incorretos.';
  if (msg.contains('email already') || msg.contains('user already registered')) {
    return 'Este email já está registado.';
  }
  // Trigger da migration 0066 em auth.users: o GoTrue não passa a mensagem
  // do trigger e responde só "Database error saving new user". Nada mais
  // corre ao criar o utilizador, por isso a causa realista é esta.
  if (msg.contains('email_recently_deleted') ||
      msg.contains('database error saving new user')) {
    return recentlyDeletedEmailMessage;
  }
  if (msg.contains('email not confirmed') || msg.contains('email_not_confirmed')) {
    return 'Confirme o seu email antes de entrar. Verifique a sua caixa de entrada.';
  }
  if (msg.contains('weak_password') || msg.contains('password')) {
    return weakPasswordMessage;
  }
  if (msg.contains('too many requests') ||
      msg.contains('rate_limit') ||
      msg.contains('over_request_rate_limit') ||
      msg.contains('over_email_send_rate_limit')) {
    return 'Demasiadas tentativas. Aguarde alguns minutos e tente novamente.';
  }

  // O Supabase Auth não conseguiu enviar o email do código (SMTP lento ou
  // em baixo): "Error sending confirmation email" / "recovery email".
  if (msg.contains('error sending') && msg.contains('email')) {
    return 'Não foi possível enviar o email agora. Aguarde um momento e '
        'tente novamente.';
  }

  // Limite anti-spam da policy de INSERT de job_requests (migration 0042):
  // é a única razão realista para a RLS recusar um pedido criado pela app.
  if (msg.contains('row-level security') && msg.contains('job_requests')) {
    return 'Já criou vários pedidos na última hora. Aguarde um pouco e tente novamente.';
  }
  // Validações novas das RPCs (migration 0042): a mensagem já é para o
  // utilizador.
  if (msg.contains('pelo menos amanhã')) {
    return 'A nova data tem de ser pelo menos amanhã.';
  }
  if (msg.contains('maior que zero')) {
    return 'O valor tem de ser maior que zero.';
  }

  // Regra da véspera de `cancel_job` e `propose_reschedule`: a mensagem
  // do servidor diz "24h de antecedência" mas compara datas (só até ao dia
  // anterior ao trabalho).
  if (msg.contains('antecedência')) {
    if (msg.contains('remarcar')) {
      return 'Só pode remarcar até à véspera do trabalho.';
    }
    if (msg.contains('cancelamento')) {
      return 'Só pode cancelar até à véspera do trabalho.';
    }
    return 'Esta ação só é possível até à véspera do trabalho.';
  }
  if (msg.contains('remarcação pendente')) {
    if (msg.contains('sem remarcação')) {
      return 'Esta remarcação já foi respondida. Atualize o pedido.';
    }
    return 'Já existe uma remarcação pendente. Aguarde a resposta.';
  }

  // Genéricos
  if (msg.contains('24') && (msg.contains('hour') || msg.contains('hora'))) {
    return 'Esta ação requer pelo menos 24h de antecedência.';
  }
  if (msg.contains('already') && msg.contains('proposal')) {
    return 'Já enviou uma proposta para este pedido.';
  }
  if (msg.contains('duplicate') || msg.contains('unique constraint')) {
    return 'Este registo já existe.';
  }
  if (msg.contains('permission denied') ||
      msg.contains('row-level security') ||
      msg.contains('insufficient_privilege')) {
    return 'Não tem permissão para esta ação.';
  }
  if (msg.contains('dia do trabalho')) {
    return 'Só pode marcar como concluído a partir do dia do trabalho.';
  }
  if (msg.contains('foto de conclusão')) {
    return 'Não foi possível guardar a foto. Tente novamente ou conclua sem foto.';
  }
  if (msg.contains('não autorizado') ||
      msg.contains('não está a aguardar') ||
      msg.contains('not authorized') ||
      msg.contains('invalid state') ||
      msg.contains('estado inválido')) {
    return 'Esta ação já não é válida. O estado do pedido pode ter mudado. Atualize e tente novamente.';
  }

  // RAISE EXCEPTION das RPCs (P0001): o texto é escrito para a pessoa, em
  // português ("Chegaste aos 5 trabalhos deste mês…", "O dia proposto já
  // passou…"). Melhor do que o genérico quando nada acima o reconheceu.
  if (e is PostgrestException && e.code == 'P0001') {
    final serverMessage = e.message.trim();
    if (serverMessage.isNotEmpty) return serverMessage;
  }

  return unexpectedErrorMessage;
}

/// `true` quando a RPC chamada não existe na base de dados (o PostgREST
/// responde `PGRST202`): a app já conhece uma função cuja migration ainda
/// não foi aplicada.
bool isMissingRpcError(Object e) =>
    e is PostgrestException && e.code == 'PGRST202';

/// Mensagem para o erro de uma RPC recente (ex.: `delete_my_account`,
/// `update_job_request`, migration 0049):
/// - função em falta (migration por aplicar) → [unavailableMessage];
/// - recusa levantada pela própria função (`RAISE EXCEPTION`, código
///   `P0001`) → a mensagem dela, que já vem escrita em português para o
///   utilizador;
/// - o resto → [friendlyError].
String rpcErrorMessage(Object e, {required String unavailableMessage}) {
  if (isMissingRpcError(e)) return unavailableMessage;
  if (e is PostgrestException && e.code == 'P0001') {
    final message = e.message.trim();
    if (message.isNotEmpty) return message;
  }
  return friendlyError(e);
}
