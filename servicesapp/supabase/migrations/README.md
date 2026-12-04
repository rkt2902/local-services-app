# supabase/migrations

## Estado a 2026-12-04

**As migrations até à `0087` estão aplicadas na BD viva** (projeto
`twpflvcoyeiysnychkom`): até à `0077` confirmado pelo Henrique a 2026-11-13, a `0078`
corrida a 2026-11-16, da `0079` à `0082` a 2026-11-17, da `0083` à `0086` confirmadas a
2026-12-04 e a `0087` aplicada a 2026-12-04. A `0050` nunca foi usada (o número ficou
reservado para uma thread que não chegou a criar a migration).

A `0088` (modelos de convite por situação) está criada mas **não aplicada**: aplicar
no SQL Editor depois da `0087`, antes de publicar a nova `send-invite`.

**Próxima migration nova: `0089`.** Antes de numerar, confirmar com
`ls servicesapp/supabase/migrations` no `main`, porque threads paralelas também criam
migrations.

O Claude Code nunca aplica migrations: só cria o `.sql`. O Henrique aplica-as no SQL
Editor do Supabase e confirma.

## Ficheiros

| Ficheiro | O que faz | Estado |
|---|---|---|
| `0001_consolidated_baseline.sql` | Schema completo da BD viva a 2026-07-09 (substitui `archive/`) | aplicada |
| `0033`–`0037` | Cartão público do worker, descoberta de ajudantes com pagamento, RPC única de "Os meus trabalhos", cascade de `profiles`, cartão frota | aplicadas (2026-09-09) |
| `0038`–`0040` | "As minhas avaliações", foto do principal nos pedidos de ajuda, 4 RPCs de identidade da contraparte | aplicadas (confirmado por dump a 2026-10-16) |
| `0041_push_notifications.sql` | `device_tokens`, registo de tokens, trigger que chama a Edge Function `send-push` | aplicada (2026-10-16) |
| `0042_security_hardening.sql` | Review de segurança: autorização em `cancel_job`/`reject_proposal`, escritas só por RPC, REVOKE a anon, índices | aplicada (2026-10-16) |
| `0043_job_location_privacy.sql` | Morada exata escondida até a proposta ser aceite (`location_area`, `get_job_by_id`) | aplicada (2026-10-16) |
| `0044_rpc_identity_and_policy_perf.sql` | RPCs sem `p_worker_id`, policies com `(SELECT auth.uid())` | aplicada (2026-10-17) |
| `0045_service_catalog.sql` | Jardinagem, Agricultura e Floresta, 33 tipos com ícone e ordem | aplicada (2026-10-17) |
| `0046_job_day_rules.sql` | Concluir só a partir do dia, foto de conclusão, expiração, lembretes | aplicada (2026-10-17) |
| `0047_candidate_message.sql` | Mensagem do candidato a ajudante no lobby | aplicada |
| `0048_worker_helper_flow_fixes.sql` | `apply_to_help_request`, avisos novos, histórico no quadro, telefone dos ajudantes | aplicada |
| `0049_pending_decisions.sql` | Eliminar conta, editar pedido, gestão da equipa, avisos com contexto, fecho aos 14 dias | aplicada |
| `0051_worker_showcase.sql` | Destaques e redes sociais do jardineiro | aplicada |
| `0052_job_start_flow.sql` | Iniciar trabalho, fotos de antes e depois, confirmação automática em 48h | aplicada |
| `0053_worker_jobs_board_cards.sql` | Colunas novas em `get_worker_job_board` (design A2) | aplicada |
| `0054_help_requests_job_day_and_alerts.sql` | Pedidos de ajuda fecham no dia, avisos só a quem faz o serviço | aplicada |
| `0055_team_flow_improvements.sql` | Equipa visível ao cliente, desistir até à véspera, aprovação automática em 24h | aplicada |
| `0056_worker_job_board_team_estimate.sql` | Total estimado com a equipa no quadro | aplicada |
| `0057_direct_requests.sql` | "Pedir de novo" ao mesmo jardineiro (reserva de 24h) | aplicada (2026-10-22) |
| `0058_proposal_pricing_and_work_days.sql` | Proposta por hora ou valor total, validade, dias de trabalho | aplicada |
| `0059_card_direct_requests_and_tracking.sql` | Pedido direto pelo cartão `/w/:id`, `on_hold`, visitas e clientes trazidos | aplicada |
| `0060_admin_and_worker_plans.sql` | Painel `/admin`, planos Grátis/Pro/Pro+, limite de 5 no Grátis | aplicada |
| `0061_hotfix_reserved_for_other.sql` | Corrige `job_reserved_for_other` (NULL escondia pedidos normais) | aplicada |
| `0062_job_followups_and_better_notifications.sql` | Lembrete às 6h, pedido mais longe às 24h, dicas da época, textos das notificações | aplicada |
| `0063_direct_context_fixed_price.sql` | "Já trabalhaste com..." com valor fechado | aplicada |
| `0064_worker_agenda.sql` | Agenda do jardineiro (trabalhos fora da app, indisponibilidades, `get_worker_agenda`) | aplicada |
| `0065_notifications_clear_and_profile_stats.sql` | "Limpar tudo" com "Desfazer", números do Perfil | aplicada (2026-10-27) |
| `0066_account_deletion_erase_and_email_block.sql` | Eliminar conta apaga tudo e bloqueia o email 90 dias | aplicada (2026-10-27) |
| `0067_plan_badges_and_earnings.sql` | Selo do plano no cartão público e nas propostas, painel de ganhos (`get_my_earnings`, só Pro) | aplicada (2026-11-12) |
| `0068`–`0073` | Ver PR #41 a #47 (planos, trabalhos por dias, lembretes, "a combinar" expira) | aplicadas (2026-11-12) |
| `0074_audit_fixes.sql` | Correções da auditoria de 12/11 (BUG-001 a BUG-009, BUG-012): bloqueios em retirar proposta e fotos, pesquisa pela base gravada, campos de execução limpos no INSERT, data no passado, limites de raio, horas, dias e textos, avaliações só com sessão, aviso de avaliação repetida | aplicada (2026-11-12) |
| `0075_web_test_fixes.sql` | Testes web de 12/11: pedido sem morada recusado no INSERT (W-2), admin sem contas eliminadas nos novos (W-7) | aplicada (2026-11-13) |
| `0076_launch_hardening.sql` | Auditoria pré-lançamento de 13/11: formato do telefone na BD (NOT VALID), índices em chaves estrangeiras, sem `TRUNCATE` para `anon`/`authenticated` | aplicada (2026-11-13) |
| `0077_help_request_slots_filled.sql` | Testes Android de 13/11 (F11): `get_help_requests_in_radius` devolve `slots_filled` para o Descobrir mostrar as vagas que faltam | aplicada (2026-11-13) |
| `0078_admin_support_tracking.sql` | Painel de suporte, fase A: `job_events` com triggers e eventos dos pedidos antigos, `admin_search`, `admin_list_jobs`, `admin_get_job`, `admin_get_job_photos`, `admin_list_clients`, `admin_get_client`, `admin_reveal_contact`; telefone mascarado em `admin_list_workers`/`admin_get_worker` | corrida no SQL Editor a 2026-11-16 (com "Run and enable RLS") |
| `0079_admin_support_resolve.sql` | Painel de suporte, fase B: `support_cases`, `support_case_notes`, `admin_notes`, estado nos `job_reports`, arquivo `ratings_hidden`/`job_photos_hidden`, RPCs de casos, reportes, cancelar/reabrir/corrigir estado, ocultar e repor, notas e registo; aviso às propostas pendentes diz quando foi o suporte | aplicada (17/11) |
| `0080_admin_accounts.sql` | Painel de suporte, fase C: `account_status` (suspensão e encerramento, só do servidor) e `get_my_account_status` para a app; trigger que impede contas suspensas de agir; suspender, reativar, aviso de encerramento com 30 dias e cron `account-closures`; `account_delete_core` partilhado por `delete_my_account` e `admin_erase_user`; exportar dados; retirar foto de perfil/portefólio (`profile_photos_hidden`); reenviar código; pontos do mapa | aplicada (17/11) |
| `0081_admin_growth.sql` | Painel, fase 3: `admin_funnel` (funil por período), `admin_export_rows` (linhas para CSV sem contactos nem moradas), `admin_notices` e `admin_notice_audience`/`admin_send_notice`/`admin_list_notices` (aviso de serviço a um grupo, tipo `admin_notice` com push, só envia se a contagem não mudou) | aplicada (17/11) |
| `0082_admin_partners_zones.sql` | Painel: cartões frota (`admin_list_fleet_cards`, `admin_review_fleet_card`, colunas `reviewed_at`/`review_message`, aviso `fleet_card_reviewed`), parceiros (`partners` com foto, códigos, QR, link, validade, visível na app e só Pro+; `admin_list_partners`, `admin_save_partner`, `admin_delete_partner`; `get_partners` para a app com a distância à base; uso na app em `partner_events` (`log_partner_event`) com os números no painel; `admin_partner_alerts`; avisos de parceiro com `admin_send_notice(..., p_partner_id)` e tipo `partner_new`; bucket `partner-images`; um parceiro de exemplo) e `admin_map_zones` (quadrados com pedidos sem resposta, cobertura e parceiros). Alterada a 16/11 antes de aplicada; se a versão anterior tiver sido corrida, renomeia `partner_locations` e apaga as funções antigas | aplicada (17/11) |
| `0083_formal_texts.sql` | Textos dos avisos, notificações e erros em tratamento formal ("O seu pedido", "Pode", "Veja") e "profissional" em vez de "jardineiro". Volta a criar 76 funções com a mesma assinatura e a lógica da última migration de cada uma, só com os textos mudados; o CSV do painel passa a ter a coluna `profissional`. Pode correr-se mais do que uma vez | aplicada (2026-12-04) |
| `0084_worker_fuel_usage.sql` | Consumo de combustível do Profissional: tabelas `fuel_types` (4 tipos) e `worker_fuel_usage`, RPCs `get_my_fuel_usage` e `set_my_fuel_usage` (só `auth.uid()`), e `admin_partner_stats` para `/admin/estatisticas` com `approx_district`. Pode correr-se mais do que uma vez | aplicada (2026-12-04) |
| `0085_admin_invite_emails.sql` | Convites por email a Profissionais pelo painel (`/admin/convites`): tabelas `admin_invites` (histórico, apagado aos 12 meses por cron `admin-invites-purge`) e `email_optouts` (quem não quer receber, fica sempre), RPCs `admin_invite_status`, `admin_invite_create`, `admin_invite_finish` (chamadas pela Edge Function `send-invite`), `admin_list_invites`, `admin_invite_set_optout` (todas com admin e segundo fator) e `invite_optout` (link do email, anónima, por token). Limite de 40 convites em 24 h. Pode correr-se mais do que uma vez | aplicada (2026-12-04) |
| `0086_admin_inbox.sql` | Caixa de entrada no painel (`/admin/caixa-entrada`): tabelas `support_inbox` (emails para suporte@, gravados pelo Email Worker da Cloudflare via Edge Function `inbox-ingest`) e `support_inbox_replies`; `inbox_ingest` (só service_role), `admin_list_inbox`, `admin_get_inbox`, `admin_inbox_set`, `admin_inbox_link_case`, `admin_inbox_reply_create` e `admin_inbox_reply_finish` (Edge Function `inbox-reply`; resposta enviada entra no caso ligado). Limpeza aos 24 meses (cron `admin-inbox-purge`), menos casos abertos. Pode correr-se mais do que uma vez | aplicada (2026-12-04) |
| `0087_fix_admin_list_clients.sql` | Corrige `admin_list_clients` (lista de Clientes do painel não carregava: `auth.users.email` é `varchar(255)` e o `RETURNS TABLE` diz `text`, erro 42804). Só acrescenta `::text`; mesma forma, `CREATE OR REPLACE` | aplicada (2026-12-04) |
| `0088_admin_invite_situations.sql` | Modelos de convite por situação: `admin_invite_templates()` (fundador, depois de uma conversa, recomendado, lembrete, Profissional, cliente, parceiro), CHECK de `admin_invites.template` (aceita ainda o antigo `founder_invite_plain` no histórico) e `admin_invite_create` a usar a lista (mesma forma, `CREATE OR REPLACE`). Pode correr-se mais do que uma vez | **criada, não aplicada** |

O detalhe de cada uma está no cabeçalho do próprio ficheiro e em `docs/ARCHITECTURE.md`
secção 7.

## Regras

- Identidade sempre por `auth.uid()` dentro da função; nenhuma RPC recebe
  `worker_id`/`client_id`/`user_id` vindo da app (classe corrigida na 0032).
- `DROP FUNCTION` explícito antes de recriar quando o `RETURNS TABLE` muda de forma, ou
  quando a lista de parâmetros muda (senão fica um overload).
- Desde a 0042, cada função nova faz `REVOKE EXECUTE ... FROM PUBLIC, anon` e
  `GRANT EXECUTE ... TO authenticated` (o Postgres dá EXECUTE a PUBLIC por omissão).
- Escritas de negócio só por RPC.
- `RETURNING` com RLS precisa de policy de INSERT e de SELECT.
- Sublinks `(SELECT auth.uid())` nas policies de SELECT de `job_requests` dão recursão
  infinita no INSERT (ciclo `job_requests` → `profiles` → `job_requests`); não os pôr lá.
- As migrations recentes podem correr-se mais do que uma vez sem erro. Dá para as
  validar num Postgres 16 local com stubs de `auth`, `storage` e `cron`; a 0041 falha aí
  por falta de `pg_net`, o resto aplica.

## Projeto novo

1. Criar o projeto Supabase e ativar `pg_cron` (e `pg_net` + Vault para a 0041, ver
   `docs/push_notifications.md`).
2. Criar os buckets públicos `avatars` e `job-photos`.
3. Correr `0001_consolidated_baseline.sql` no SQL Editor. Desde 2026-11-02 corre de
   uma vez num projeto vazio (as 3 funções usadas nas policies passaram para a secção
   5b, antes das policies).
4. Correr `0033` em diante por ordem numérica.
5. `NOTIFY pgrst, 'reload schema';`

## Drift conhecido

O trigger em `job_requests` chama-se `on_job_created` na BD viva, mas a baseline
define-o como `trigger_notify_workers_new_job` (mesma função `notify_workers_new_job()`,
mesmo evento). Renomeado à mão no Studio em algum momento; só cosmético.

## Arquivo

`archive/` tem as 31 migrations incrementais originais (0001_baseline … 0032_audit_fixes),
só para histórico e git blame. **Não aplicar**: `0001_consolidated_baseline.sql`
substitui-as. A baseline foi consolidada a partir de `supabase/snapshot_tables.csv`
(2026-07-09), de `archive/0001_baseline.sql` (funções fora do snapshot, buckets, seed) e
de `archive/0032_audit_fixes.sql` (FKs, RPCs com verificação de identidade, trigger de
papel, índices, policies de `profiles`).
