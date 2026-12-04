-- Caixa de entrada do painel (migration 0086), 28/11/2026: entrada pelo
-- Worker (service_role), lista, ficha, arquivar, ligar a um caso e
-- respostas que entram no caso. Corre depois do 10_flows.sql
-- (bash run.sh keep), na mesma BD. Pode correr antes ou depois do 97.

\set W1 '00000000-0000-0000-0000-0000000000a1'
\set AD '00000000-0000-0000-0000-0000000000ad'
\set A2 '00000000-0000-0000-0000-0000000000a9'

reset role;
select t_as('');
select email as w1mail from auth.users where id = :'W1' \gset
-- Segundo admin (também criado no 97; aqui para correr sozinho).
insert into auth.users(id, email, email_confirmed_at) values (:'A2', 'a2@teste.local', now()) on conflict do nothing;
insert into admin_users(user_id) values (:'A2') on conflict do nothing;
-- O Worker grava com service_role: pode escrever os resultados.
grant usage on schema audit to service_role;
grant insert, select on audit.results to service_role;
grant usage on sequence audit.results_seq_seq to service_role;
grant execute on all functions in schema audit to service_role;
-- Convite enviado a rui@ (o 97 apaga o seu na limpeza).
insert into admin_invites(template, recipient_name, recipient_email, subject, body_text, status, sent_at, created_by)
values ('founder_invite', 'Rui', 'rui@example.com', 'Convite', 'texto com mais de vinte carateres', 'sent', now(), :'AD');

-- ── Entrada ──
set role anon;
select audit.err('T-INB-01 anónimo não grava emails', $q$select inbox_ingest('<x@y>', 'a@b.pt', null, null, 's', 't', now())$q$, 'permission denied');
reset role;
set role authenticated;
select t_aal2(:'AD');
select audit.err('T-INB-02 nem o admin grava diretamente (só o Worker)', $q$select inbox_ingest('<x@y>', 'a@b.pt', null, null, 's', 't', now())$q$, 'permission denied');
reset role;
set role service_role;
select inbox_ingest('<m1@mail.example>', ' Ana@Example.com ', 'Ana Silva', 'suporte@projardim.pt',
  'Dúvida sobre o pedido', E'Bom dia.\nO Profissional não apareceu.', now() - interval '2 hours',
  '[{"filename": "foto.jpg", "mime_type": "image/jpeg", "size": 1200}]') as m1 \gset
select inbox_ingest('<m1@mail.example>', 'ana@example.com', null, null, 'x', 'y', now()) as m1again \gset
select inbox_ingest('<m2@mail.example>', :'w1mail', null, null, 'Pergunta', 'Texto do profissional', now() - interval '1 hour') as m2 \gset
select inbox_ingest('', 'rui@example.com', 'Rui', null, 'Re: Convite', 'Sim, quero entrar', now()) as m3 \gset
select audit.err('T-INB-04 remetente inválido recusado', $q$select inbox_ingest('<m9@x>', 'sem-arroba', null, null, 's', 't', now())$q$, 'Remetente inválido');
select inbox_ingest('<m5@x>', 'f@x.pt', null, null, 'f', 'f', now() + interval '3 days') as m5 \gset
reset role;
-- Na Supabase o service_role passa a RLS; aqui confere-se como postgres.
select audit.eq('T-INB-03 repetir o mesmo Message-ID devolve o mesmo email e não duplica',
  format($q$select (%L = %L)::text || '|' || (select count(*) from support_inbox where message_id = '<m1@mail.example>')::text || '|' || (select subject from support_inbox where id = %L)$q$, :'m1', :'m1again', :'m1'),
  'true|1|Dúvida sobre o pedido');
select audit.eq('T-INB-05 data no futuro fica agora', format($q$select (received_at <= now())::text from support_inbox where id = %L$q$, :'m5'), 'true');
select audit.eq('T-INB-06 email em minúsculas e sem Message-ID recebe um id estável',
  format($q$select (select from_email from support_inbox where id = %L) || '|' || (select message_id like 'sem-id:%%' from support_inbox where id = %L)::text$q$, :'m1', :'m3'),
  'ana@example.com|true');
delete from support_inbox where message_id = '<m5@x>';

-- ── Acesso ──
set role anon;
select t_as('');
select audit.err('T-INB-07 sem sessão não lista', $q$select * from admin_list_inbox()$q$, 'permission denied');
reset role;
set role authenticated;
select t_as(:'W1');
select audit.err('T-INB-08 utilizador normal não lista', $q$select * from admin_list_inbox()$q$, 'Sem acesso');
select audit.err('T-INB-09 utilizador normal não abre', format($q$select admin_get_inbox(%L)$q$, :'m1'), 'Sem acesso');
select audit.err('T-INB-10 tabela fechada', $q$select count(*) from support_inbox$q$, 'permission denied');
select t_as(:'AD');
select audit.err('T-INB-11 admin sem segundo fator não lista', $q$select * from admin_list_inbox()$q$, 'Sem acesso');
select audit.err('T-INB-12 admin sem segundo fator não responde', format($q$select * from admin_inbox_reply_create(%L, 'olá')$q$, :'m1'), 'Sem acesso');

-- ── Lista e ficha ──
select t_aal2(:'AD');
select audit.eq('T-INB-13 lista do mais recente, por ler e com total',
  $q$select string_agg(from_email, ',' order by received_at desc) || '|' || max(unread_count) || '|' || max(total_count) from admin_list_inbox()$q$,
  'rui@example.com,' || :'w1mail' || ',ana@example.com|3|3');
select audit.eq('T-INB-14 conta encontrada pelo email e convidado',
  $q$select string_agg(from_email || ':' || coalesce(person_role, '-') || ':' || invited::text, ',' order by from_email) from admin_list_inbox()$q$,
  'ana@example.com:-:false,rui@example.com:-:true,' || :'w1mail' || ':worker:false');
select audit.eq('T-INB-15 pesquisa por assunto', $q$select count(*)::text from admin_list_inbox('inbox', 'pedido')$q$, '1');
select audit.eq('T-INB-16 ficha traz anexos', format($q$select admin_get_inbox(%L)->'attachments'->0->>'filename'$q$, :'m1'), 'foto.jpg');
select audit.eq('T-INB-16b abrir marca como lido', format($q$select (read_at is not null)::text from admin_list_inbox() where id = %L$q$, :'m1'), 'true');
select audit.eq('T-INB-17 por ler desce', $q$select count(*)::text from admin_list_inbox('unread')$q$, '2');
select audit.ok('T-INB-18 marcar como por ler', format($q$select admin_inbox_set(%L, false)$q$, :'m1'));
select audit.eq('T-INB-19 volta a estar por ler', $q$select count(*)::text from admin_list_inbox('unread')$q$, '3');
select audit.ok('T-INB-20 arquivar', format($q$select admin_inbox_set(%L, null, true)$q$, :'m2'));
select audit.eq('T-INB-21 arquivado sai da entrada e aparece em arquivados',
  $q$select (select count(*) from admin_list_inbox())::text || '|' || (select count(*) from admin_list_inbox('archived'))::text$q$, '2|1');
select audit.err('T-INB-22 filtro inválido', $q$select * from admin_list_inbox('lixo')$q$, 'Filtro inválido');
select audit.err('T-INB-23 email que não existe', $q$select admin_get_inbox('7c9e6679-7425-40de-944b-e07fc1f90ae7')$q$, 'Email não encontrado');

-- ── Caso e respostas ──
select admin_case_create('help', 'Profissional não apareceu', null, null, null, 'ana@example.com') as case1 \gset
select audit.ok('T-INB-24 liga o email ao caso', format($q$select admin_inbox_link_case(%L, %L)$q$, :'m1', :'case1'));
select audit.err('T-INB-25 caso que não existe', format($q$select admin_inbox_link_case(%L, '7c9e6679-7425-40de-944b-e07fc1f90ae7')$q$, :'m1'), 'Caso não encontrado');
select reply_id as r1, to_email as r1to, subject as r1subj, in_reply_to as r1irt
from admin_inbox_reply_create(:'m1', 'Bom dia, Ana. Vamos ver.') \gset
select audit.eq('T-INB-26 resposta vai para quem escreveu, com Re: e na mesma conversa',
  format($q$select %L || '|' || %L || '|' || %L$q$, :'r1to', :'r1subj', :'r1irt'),
  'ana@example.com|Re: Dúvida sobre o pedido|<m1@mail.example>');
select audit.err('T-INB-27 duplo clique recusado', format($q$select * from admin_inbox_reply_create(%L, 'outra')$q$, :'m1'), 'Já há uma resposta');
select t_aal2(:'A2');
select audit.err('T-INB-28 outro admin não marca a resposta', format($q$select admin_inbox_reply_finish(%L, true)$q$, :'r1'), 'já não está pendente');
select t_aal2(:'AD');
select audit.ok('T-INB-29 marca enviada', format($q$select admin_inbox_reply_finish(%L, true, '<r1@brevo>')$q$, :'r1'));
select audit.eq('T-INB-30 a resposta entra no caso e conta como primeira resposta',
  format($q$select (select count(*) from jsonb_array_elements(admin_get_case(%L)->'notes') n where n->>'kind' = 'reply')::text$q$, :'case1'),
  '1');
select audit.eq('T-INB-31 ficha mostra a resposta e o caso',
  format($q$select (admin_get_inbox(%L)->'replies'->0->>'status') || '|' || (admin_get_inbox(%L)->>'case_status')$q$, :'m1', :'m1'),
  'sent|open');
select audit.eq('T-INB-32 lista mostra respondido e o número do caso',
  format($q$select (replied_at is not null)::text || '|' || (case_number is not null)::text from admin_list_inbox() where id = %L$q$, :'m1'),
  'true|true');
select audit.err('T-INB-33 resposta vazia', format($q$select * from admin_inbox_reply_create(%L, ' ')$q$, :'m3'), 'vazia');
select reply_id as r3, subject as r3subj, coalesce(in_reply_to, 'null') as r3irt from admin_inbox_reply_create(:'m3', 'Ótimo, vamos ativar.') \gset
select audit.eq('T-INB-34 assunto que já começa por Re: e sem Message-ID',
  format($q$select %L || '|' || %L$q$, :'r3subj', :'r3irt'), 'Re: Convite|null');
select audit.ok('T-INB-35 falhada guarda o erro', format($q$select admin_inbox_reply_finish(%L, false, null, 'Brevo 401')$q$, :'r3'));
select audit.ok('T-INB-36 depois de falhar pode tentar outra vez', format($q$select * from admin_inbox_reply_create(%L, 'Outra vez')$q$, :'m3'));

-- ── Registo e limpeza ──
reset role;
select audit.eq('T-INB-37 consultas e respostas ficam no registo',
  $q$select (count(*) filter (where action = 'view_inbox') > 0)::text || '|' || (count(*) filter (where action = 'inbox_reply'))::text || '|' || (count(*) filter (where action = 'inbox_link_case'))::text
     from admin_actions where action in ('view_inbox', 'inbox_reply', 'inbox_link_case')$q$,
  'true|3|1');
update support_inbox set received_at = now() - interval '25 months';
select audit.eq('T-INB-38 limpeza apaga o antigo', $q$select purge_old_inbox()::text$q$, '2');
select audit.eq('T-INB-38b fica só o do caso aberto', format($q$select string_agg(id::text, ',') from support_inbox$q$), :'m1');
set role authenticated;
select t_as(:'AD');
select audit.err('T-INB-39 limpeza só pelo cron', $q$select purge_old_inbox()$q$, 'permission denied');
reset role;

select format('%s | %s | %s', case when ok then 'PASS' else 'FAIL' end, id, coalesce(detail, ''))
from audit.results where id like 'T-INB-%' order by seq;
select format('TOTAL %s | PASS %s | FAIL %s', count(*), count(*) filter (where ok), count(*) filter (where not ok))
from audit.results where id like 'T-INB-%';
