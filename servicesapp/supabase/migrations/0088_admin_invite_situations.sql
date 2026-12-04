-- 0088: modelos de convite por situação (/admin/convites).
--
-- Antes havia 3 modelos, todos para Profissionais fundadores. Passa a haver
-- um modelo por situação: fundador (convite, depois de uma conversa,
-- recomendado por um colega, lembrete), Profissional depois do lançamento,
-- cliente e parceiro. Todos saem com o desenho ProJardim (o HTML é montado
-- na app, em admin_invite_templates.dart). O 'founder_invite_plain' antigo
-- continua aceite na tabela para o histórico, mas já não se envia.
--
-- Muda só a lista de modelos aceites: a CHECK da tabela e a validação da
-- admin_invite_create (mesma assinatura e mesmo RETURNS TABLE, por isso
-- CREATE OR REPLACE chega). Pode correr-se mais do que uma vez.

-- Modelos que se podem enviar hoje (a app e a Edge Function send-invite
-- têm a mesma lista).
CREATE OR REPLACE FUNCTION public.admin_invite_templates()
RETURNS text[]
LANGUAGE sql
IMMUTABLE
AS $function$
  SELECT ARRAY[
    'founder_invite',
    'founder_after_chat',
    'founder_referral',
    'founder_reminder',
    'pro_invite',
    'client_invite',
    'partner_invite'
  ]::text[]
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_invite_templates() FROM PUBLIC, anon, authenticated;

ALTER TABLE public.admin_invites DROP CONSTRAINT IF EXISTS admin_invites_template_check;
ALTER TABLE public.admin_invites ADD CONSTRAINT admin_invites_template_check
  CHECK (template = ANY (public.admin_invite_templates() || ARRAY['founder_invite_plain']::text[]));

CREATE OR REPLACE FUNCTION public.admin_invite_create(
  p_template        text,
  p_recipient_name  text,
  p_recipient_email text,
  p_subject         text,
  p_body_text       text
)
RETURNS TABLE(id uuid, optout_token uuid)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_name    text := btrim(COALESCE(p_recipient_name, ''));
  v_email   text := public.admin_invite_normalize_email(p_recipient_email);
  v_subject text := btrim(COALESCE(p_subject, ''));
  v_body    text := btrim(COALESCE(p_body_text, ''));
  v_id      uuid;
  v_token   uuid;
BEGIN
  PERFORM public.assert_verified_admin();
  IF p_template IS NULL OR NOT (p_template = ANY (public.admin_invite_templates())) THEN
    RAISE EXCEPTION 'Modelo de email inválido.';
  END IF;
  IF length(v_name) < 2 OR length(v_name) > 80 THEN
    RAISE EXCEPTION 'O nome tem de ter entre 2 e 80 carateres.';
  END IF;
  IF length(v_email) > 254 OR v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
    RAISE EXCEPTION 'O email não parece válido.';
  END IF;
  IF length(v_subject) < 3 OR length(v_subject) > 150 THEN
    RAISE EXCEPTION 'O assunto tem de ter entre 3 e 150 carateres.';
  END IF;
  IF length(v_body) < 20 OR length(v_body) > 6000 THEN
    RAISE EXCEPTION 'O texto do email está vazio ou é demasiado longo.';
  END IF;
  IF EXISTS (SELECT 1 FROM email_optouts o WHERE o.email = v_email) THEN
    RAISE EXCEPTION 'Este email pediu para não receber mais mensagens. Não é possível enviar.';
  END IF;
  -- Duplo clique, ou o mesmo modelo outra vez no mesmo dia. Um envio
  -- 'pending' com mais de 10 minutos ficou a meio e já não conta.
  IF EXISTS (SELECT 1 FROM admin_invites i
             WHERE i.recipient_email = v_email
               AND i.template = p_template
               AND i.created_at > now() - interval '24 hours'
               AND (i.status = 'sent'
                    OR (i.status = 'pending' AND i.created_at > now() - interval '10 minutes'))) THEN
    RAISE EXCEPTION 'Este email já recebeu este modelo nas últimas 24 horas.';
  END IF;
  IF (SELECT count(*) FROM admin_invites i
      WHERE i.status IN ('pending', 'sent')
        AND i.created_at > now() - interval '24 hours') >= public.admin_invite_daily_limit() THEN
    RAISE EXCEPTION 'Chegou ao limite de % convites em 24 horas. Tente amanhã.',
      public.admin_invite_daily_limit();
  END IF;

  INSERT INTO admin_invites (template, recipient_name, recipient_email, subject, body_text, created_by)
  VALUES (p_template, v_name, v_email, v_subject, v_body, auth.uid())
  RETURNING admin_invites.id, admin_invites.optout_token INTO v_id, v_token;

  PERFORM public.admin_log('invite_create', v_id, jsonb_build_object(
    'template', p_template, 'domain', split_part(v_email, '@', 2)));

  id := v_id;
  optout_token := v_token;
  RETURN NEXT;
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_invite_create(text, text, text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_invite_create(text, text, text, text, text) TO authenticated, service_role;
