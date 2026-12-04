-- 0086: caixa de entrada de email no painel de admin (/admin/caixa-entrada).
--
-- Os emails para suporte@projardim.pt chegam à Cloudflare (Email Routing).
-- Um Email Worker (servicesapp/cloudflare/inbox-worker) reencaminha cada
-- um para o Gmail, como hoje, e manda uma cópia já lida (remetente,
-- assunto, texto, nomes dos anexos) para a Edge Function `inbox-ingest`,
-- que a grava com `inbox_ingest` (só service_role). Os anexos não se
-- guardam: ficam no Gmail.
--
-- No painel: lista por ler/arquivados, ficha com a conta de quem escreveu
-- (pelo email), "Abrir caso" (liga à Caixa de suporte) e "Responder", que
-- envia pela Edge Function `inbox-reply` (Brevo, de suporte@) com as
-- RPCs admin_inbox_reply_create / admin_inbox_reply_finish. Uma resposta
-- num email ligado a um caso fica também como resposta no caso.
--
-- Os emails apagam-se aos 24 meses, menos os de casos ainda abertos
-- (cron). Tudo com auth.uid(); pode correr-se mais do que uma vez.

-- ── 1. Tabelas ──────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.support_inbox (
  id           uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  message_id   text        NOT NULL UNIQUE,
  from_email   text        NOT NULL CHECK (from_email = lower(from_email)),
  from_name    text,
  to_email     text,
  subject      text        NOT NULL DEFAULT '',
  body_text    text        NOT NULL DEFAULT '',
  attachments  jsonb       NOT NULL DEFAULT '[]'::jsonb,
  received_at  timestamptz NOT NULL DEFAULT now(),
  read_at      timestamptz,
  archived_at  timestamptz,
  case_id      uuid        REFERENCES public.support_cases(id) ON DELETE SET NULL,
  created_at   timestamptz NOT NULL DEFAULT now(),
  CHECK (char_length(subject) <= 500 AND char_length(body_text) <= 60000
         AND char_length(COALESCE(from_name, '')) <= 200)
);
CREATE INDEX IF NOT EXISTS support_inbox_received_idx ON public.support_inbox (received_at DESC);
CREATE INDEX IF NOT EXISTS support_inbox_from_idx ON public.support_inbox (from_email);
ALTER TABLE public.support_inbox ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.support_inbox FROM anon, authenticated;

CREATE TABLE IF NOT EXISTS public.support_inbox_replies (
  id                  uuid        PRIMARY KEY DEFAULT gen_random_uuid(),
  inbox_id            uuid        NOT NULL REFERENCES public.support_inbox(id) ON DELETE CASCADE,
  body_text           text        NOT NULL CHECK (char_length(body_text) <= 20000),
  status              text        NOT NULL DEFAULT 'pending'
                      CHECK (status IN ('pending', 'sent', 'failed')),
  provider_message_id text,
  error               text,
  created_by          uuid        REFERENCES auth.users(id) ON DELETE SET NULL,
  created_at          timestamptz NOT NULL DEFAULT now(),
  sent_at             timestamptz
);
CREATE INDEX IF NOT EXISTS support_inbox_replies_inbox_idx ON public.support_inbox_replies (inbox_id, created_at);
ALTER TABLE public.support_inbox_replies ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.support_inbox_replies FROM anon, authenticated;

-- ── 2. Entrada (Edge Function inbox-ingest, service_role) ───────

DROP FUNCTION IF EXISTS public.inbox_ingest(text, text, text, text, text, text, timestamptz, jsonb);
CREATE FUNCTION public.inbox_ingest(
  p_message_id  text,
  p_from_email  text,
  p_from_name   text,
  p_to_email    text,
  p_subject     text,
  p_body_text   text,
  p_received_at timestamptz,
  p_attachments jsonb DEFAULT '[]'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_id    uuid;
  v_from  text := lower(btrim(COALESCE(p_from_email, '')));
  v_msgid text := left(btrim(COALESCE(p_message_id, '')), 500);
BEGIN
  IF v_from = '' OR v_from !~ '^[^@\s]+@[^@\s]+$' THEN
    RAISE EXCEPTION 'Remetente inválido.';
  END IF;
  IF v_msgid = '' THEN
    -- Sem Message-ID: um id estável a partir do conteúdo evita duplicados
    -- quando o Worker repete o envio.
    v_msgid := 'sem-id:' || md5(v_from || COALESCE(p_subject, '') || COALESCE(p_body_text, '')
                               || COALESCE(p_received_at::text, ''));
  END IF;
  INSERT INTO support_inbox (message_id, from_email, from_name, to_email, subject,
                             body_text, attachments, received_at)
  VALUES (v_msgid, left(v_from, 320), NULLIF(left(btrim(COALESCE(p_from_name, '')), 200), ''),
          NULLIF(left(lower(btrim(COALESCE(p_to_email, ''))), 320), ''),
          left(btrim(COALESCE(p_subject, '')), 500),
          left(COALESCE(p_body_text, ''), 60000),
          CASE WHEN jsonb_typeof(p_attachments) = 'array' THEN p_attachments ELSE '[]'::jsonb END,
          LEAST(COALESCE(p_received_at, now()), now()))
  ON CONFLICT (message_id) DO NOTHING
  RETURNING id INTO v_id;
  IF v_id IS NULL THEN
    SELECT id INTO v_id FROM support_inbox WHERE message_id = v_msgid;
  END IF;
  RETURN v_id;
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.inbox_ingest(text, text, text, text, text, text, timestamptz, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.inbox_ingest(text, text, text, text, text, text, timestamptz, jsonb) TO service_role;

-- Conta da app com este email (o mais recente, se houver vários).
CREATE OR REPLACE FUNCTION public.inbox_person_for_email(p_email text)
RETURNS uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
  SELECT p.id FROM auth.users u JOIN profiles p ON p.id = u.id
  WHERE lower(u.email) = lower(p_email)
  ORDER BY u.created_at DESC LIMIT 1
$function$;
REVOKE EXECUTE ON FUNCTION public.inbox_person_for_email(text) FROM PUBLIC, anon, authenticated;

-- ── 3. Lista e ficha ────────────────────────────────────────────

-- p_box: 'inbox' (não arquivados, por omissão), 'unread', 'archived', 'all'.
DROP FUNCTION IF EXISTS public.admin_list_inbox(text, text, integer, integer);
CREATE FUNCTION public.admin_list_inbox(
  p_box    text    DEFAULT 'inbox',
  p_search text    DEFAULT NULL,
  p_limit  integer DEFAULT 30,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id            uuid,
  from_email    text,
  from_name     text,
  subject       text,
  snippet       text,
  received_at   timestamptz,
  read_at       timestamptz,
  archived_at   timestamptz,
  replied_at    timestamptz,
  case_id       uuid,
  case_number   integer,
  person_id     uuid,
  person_name   text,
  person_role   text,
  invited       boolean,
  attachments   integer,
  unread_count  bigint,
  total_count   bigint
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_q   text := NULLIF(btrim(COALESCE(p_search, '')), '');
  v_box text := COALESCE(p_box, 'inbox');
BEGIN
  PERFORM public.assert_verified_admin();
  IF v_box NOT IN ('inbox', 'unread', 'archived', 'all') THEN
    RAISE EXCEPTION 'Filtro inválido.';
  END IF;
  RETURN QUERY
  WITH base AS (
    SELECT m.*, public.inbox_person_for_email(m.from_email) AS pid
    FROM support_inbox m
    WHERE (v_box = 'all'
           OR (v_box = 'inbox' AND m.archived_at IS NULL)
           OR (v_box = 'unread' AND m.archived_at IS NULL AND m.read_at IS NULL)
           OR (v_box = 'archived' AND m.archived_at IS NOT NULL))
      AND (v_q IS NULL OR m.from_email ILIKE '%' || v_q || '%'
           OR m.from_name ILIKE '%' || v_q || '%' OR m.subject ILIKE '%' || v_q || '%')
  )
  SELECT b.id, b.from_email, b.from_name, b.subject,
         left(regexp_replace(b.body_text, '\s+', ' ', 'g'), 160),
         b.received_at, b.read_at, b.archived_at,
         (SELECT max(r.sent_at) FROM support_inbox_replies r WHERE r.inbox_id = b.id AND r.status = 'sent'),
         b.case_id, c.number, b.pid, p.full_name, p.role,
         EXISTS (SELECT 1 FROM admin_invites i WHERE i.recipient_email = b.from_email AND i.status = 'sent'),
         jsonb_array_length(b.attachments),
         (SELECT count(*) FROM support_inbox u WHERE u.read_at IS NULL AND u.archived_at IS NULL),
         count(*) OVER ()
  FROM base b
  LEFT JOIN support_cases c ON c.id = b.case_id
  LEFT JOIN profiles p ON p.id = b.pid
  ORDER BY b.received_at DESC
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 30), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_list_inbox(text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_inbox(text, text, integer, integer) TO authenticated, service_role;

-- Ficha de um email. Marca como lido e regista a consulta.
DROP FUNCTION IF EXISTS public.admin_get_inbox(uuid);
CREATE FUNCTION public.admin_get_inbox(p_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_m   support_inbox;
  v_pid uuid;
  v_out jsonb;
BEGIN
  PERFORM public.assert_verified_admin();
  UPDATE support_inbox SET read_at = COALESCE(read_at, now()) WHERE id = p_id
  RETURNING * INTO v_m;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Email não encontrado.';
  END IF;
  v_pid := public.inbox_person_for_email(v_m.from_email);
  SELECT jsonb_build_object(
    'id', v_m.id, 'message_id', v_m.message_id,
    'from_email', v_m.from_email, 'from_name', v_m.from_name, 'to_email', v_m.to_email,
    'subject', v_m.subject, 'body_text', v_m.body_text, 'attachments', v_m.attachments,
    'received_at', v_m.received_at, 'read_at', v_m.read_at, 'archived_at', v_m.archived_at,
    'case_id', v_m.case_id,
    'case_number', (SELECT c.number FROM support_cases c WHERE c.id = v_m.case_id),
    'case_status', (SELECT c.status FROM support_cases c WHERE c.id = v_m.case_id),
    'person_id', v_pid,
    'person_name', (SELECT p.full_name FROM profiles p WHERE p.id = v_pid),
    'person_role', (SELECT p.role FROM profiles p WHERE p.id = v_pid),
    'invited', EXISTS (SELECT 1 FROM admin_invites i WHERE i.recipient_email = v_m.from_email AND i.status = 'sent'),
    'opted_out', EXISTS (SELECT 1 FROM email_optouts o WHERE o.email = v_m.from_email),
    'earlier_count', (SELECT count(*) FROM support_inbox o
                      WHERE o.from_email = v_m.from_email AND o.id <> v_m.id),
    'replies', COALESCE((SELECT jsonb_agg(jsonb_build_object(
        'id', r.id, 'body_text', r.body_text, 'status', r.status, 'error', r.error,
        'created_at', r.created_at, 'sent_at', r.sent_at, 'admin_email', u.email)
        ORDER BY r.created_at)
      FROM support_inbox_replies r LEFT JOIN auth.users u ON u.id = r.created_by
      WHERE r.inbox_id = v_m.id), '[]'::jsonb)
  ) INTO v_out;
  PERFORM public.admin_log('view_inbox', v_m.id, '{}'::jsonb);
  RETURN v_out;
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_get_inbox(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_inbox(uuid) TO authenticated, service_role;

-- Lido/não lido e arquivado. NULL = não muda.
DROP FUNCTION IF EXISTS public.admin_inbox_set(uuid, boolean, boolean);
CREATE FUNCTION public.admin_inbox_set(p_id uuid, p_read boolean DEFAULT NULL, p_archived boolean DEFAULT NULL)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_verified_admin();
  UPDATE support_inbox
  SET read_at = CASE WHEN p_read IS NULL THEN read_at
                     WHEN p_read THEN COALESCE(read_at, now()) ELSE NULL END,
      archived_at = CASE WHEN p_archived IS NULL THEN archived_at
                         WHEN p_archived THEN COALESCE(archived_at, now()) ELSE NULL END
  WHERE id = p_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Email não encontrado.';
  END IF;
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_inbox_set(uuid, boolean, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_inbox_set(uuid, boolean, boolean) TO authenticated, service_role;

-- Liga o email a um caso (o "Abrir caso" cria-o primeiro com admin_case_create).
DROP FUNCTION IF EXISTS public.admin_inbox_link_case(uuid, uuid);
CREATE FUNCTION public.admin_inbox_link_case(p_id uuid, p_case_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_verified_admin();
  IF p_case_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM support_cases WHERE id = p_case_id) THEN
    RAISE EXCEPTION 'Caso não encontrado.';
  END IF;
  UPDATE support_inbox SET case_id = p_case_id WHERE id = p_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Email não encontrado.';
  END IF;
  PERFORM public.admin_log('inbox_link_case', p_id, jsonb_build_object('case_id', p_case_id));
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_inbox_link_case(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_inbox_link_case(uuid, uuid) TO authenticated, service_role;

-- ── 4. Responder (Edge Function inbox-reply) ────────────────────

DROP FUNCTION IF EXISTS public.admin_inbox_reply_create(uuid, text);
CREATE FUNCTION public.admin_inbox_reply_create(p_id uuid, p_body text)
RETURNS TABLE(reply_id uuid, to_email text, to_name text, subject text, in_reply_to text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_m    support_inbox;
  v_body text := btrim(COALESCE(p_body, ''));
  v_id   uuid;
BEGIN
  PERFORM public.assert_verified_admin();
  SELECT * INTO v_m FROM support_inbox m WHERE m.id = p_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Email não encontrado.';
  END IF;
  IF length(v_body) < 2 OR length(v_body) > 20000 THEN
    RAISE EXCEPTION 'A resposta está vazia ou é demasiado longa.';
  END IF;
  IF EXISTS (SELECT 1 FROM support_inbox_replies r
             WHERE r.inbox_id = p_id AND r.status = 'pending'
               AND r.created_at > now() - interval '2 minutes') THEN
    RAISE EXCEPTION 'Já há uma resposta a ser enviada. Aguarde um momento.';
  END IF;
  INSERT INTO support_inbox_replies (inbox_id, body_text, created_by)
  VALUES (p_id, v_body, auth.uid())
  RETURNING id INTO v_id;
  PERFORM public.admin_log('inbox_reply', p_id, '{}'::jsonb);

  reply_id := v_id;
  to_email := v_m.from_email;
  to_name := v_m.from_name;
  subject := CASE WHEN v_m.subject ~* '^\s*re:' THEN v_m.subject
                  WHEN btrim(v_m.subject) = '' THEN 'Re: a sua mensagem'
                  ELSE 'Re: ' || v_m.subject END;
  in_reply_to := CASE WHEN v_m.message_id LIKE 'sem-id:%' THEN NULL ELSE v_m.message_id END;
  RETURN NEXT;
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_inbox_reply_create(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_inbox_reply_create(uuid, text) TO authenticated, service_role;

-- Resultado do envio. Só quem criou, e só enquanto 'pending'. Enviada:
-- o email fica lido e, se tiver caso, a resposta entra no caso.
DROP FUNCTION IF EXISTS public.admin_inbox_reply_finish(uuid, boolean, text, text);
CREATE FUNCTION public.admin_inbox_reply_finish(
  p_reply_id            uuid,
  p_ok                  boolean,
  p_provider_message_id text DEFAULT NULL,
  p_error               text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_r support_inbox_replies;
  v_case uuid;
BEGIN
  PERFORM public.assert_verified_admin();
  UPDATE support_inbox_replies r
  SET status = CASE WHEN p_ok THEN 'sent' ELSE 'failed' END,
      provider_message_id = left(p_provider_message_id, 200),
      error = CASE WHEN p_ok THEN NULL ELSE left(COALESCE(p_error, 'Erro desconhecido.'), 500) END,
      sent_at = CASE WHEN p_ok THEN now() ELSE NULL END
  WHERE r.id = p_reply_id AND r.status = 'pending' AND r.created_by = auth.uid()
  RETURNING * INTO v_r;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Esta resposta já não está pendente.';
  END IF;
  IF p_ok THEN
    UPDATE support_inbox SET read_at = COALESCE(read_at, now())
    WHERE id = v_r.inbox_id RETURNING case_id INTO v_case;
    IF v_case IS NOT NULL THEN
      PERFORM public.admin_case_add_note(v_case, v_r.body_text, 'reply');
    END IF;
  END IF;
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_inbox_reply_finish(uuid, boolean, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_inbox_reply_finish(uuid, boolean, text, text) TO authenticated, service_role;

-- ── 5. Limpeza aos 24 meses ─────────────────────────────────────

CREATE OR REPLACE FUNCTION public.purge_old_inbox()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_n integer;
BEGIN
  DELETE FROM support_inbox m
  WHERE m.received_at < now() - interval '24 months'
    AND NOT EXISTS (SELECT 1 FROM support_cases c
                    WHERE c.id = m.case_id AND c.status <> 'resolved');
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.purge_old_inbox() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.purge_old_inbox() TO service_role;

-- Verificar depois de aplicar:
--   SELECT jobname, schedule, active FROM cron.job WHERE jobname = 'admin-inbox-purge';
SELECT cron.schedule('admin-inbox-purge', '50 3 * * 0', 'SELECT purge_old_inbox()');

NOTIFY pgrst, 'reload schema';
