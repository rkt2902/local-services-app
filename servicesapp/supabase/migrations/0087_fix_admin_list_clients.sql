-- 0087: corrige a lista de Clientes do painel de admin (/admin/clientes).
--
-- admin_list_clients (0078) devolvia auth.users.email, que no Supabase é
-- varchar(255), numa coluna declarada `text` do RETURNS TABLE. Em plpgsql o
-- RETURN QUERY não converte sozinho e a chamada falhava sempre com
-- "structure of query does not match function result type" (42804), por
-- isso a lista nunca carregava. Os testes locais não apanharam porque o
-- stub de auth.users tinha email text (corrigido em tests/audit/stubs.sql).
--
-- Única mudança: u.email::text. A forma do RETURNS TABLE e a assinatura
-- não mudam, por isso CREATE OR REPLACE chega. Pode correr-se mais do que
-- uma vez.

CREATE OR REPLACE FUNCTION public.admin_list_clients(
  p_search       text    DEFAULT NULL,
  p_state        text    DEFAULT NULL,
  p_with_reports boolean DEFAULT NULL,
  p_limit        integer DEFAULT 30,
  p_offset       integer DEFAULT 0
)
RETURNS TABLE (
  client_id       uuid,
  full_name       text,
  email           text,
  phone_masked    text,
  avatar_url      text,
  created_at      timestamptz,
  last_sign_in_at timestamptz,
  deleted_at      timestamptz,
  jobs_total      integer,
  jobs_active     integer,
  avg_rating      numeric,
  rating_count    integer,
  reports_count   integer,
  total_count     integer
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_search text := NULLIF(btrim(COALESCE(p_search, '')), '');
  v_digits text := regexp_replace(COALESCE(p_search, ''), '\D', '', 'g');
BEGIN
  PERFORM public.assert_verified_admin();

  RETURN QUERY
  WITH base AS (
    SELECT p.id, p.full_name, p.phone, p.avatar_url, p.created_at, p.deleted_at,
           u.email::text AS email, u.last_sign_in_at,
           -- Reportes que envolvem o cliente: feitos por ele ou nos pedidos dele.
           (SELECT count(*)::integer FROM job_reports r
            JOIN job_requests jr ON jr.id = r.job_id
            WHERE jr.client_id = p.id OR r.reporter_id = p.id) AS x_reports
    FROM profiles p
    LEFT JOIN auth.users u ON u.id = p.id
    WHERE p.role = 'client'
      AND (p_state IS NULL
           OR (p_state = 'active'  AND p.deleted_at IS NULL)
           OR (p_state = 'deleted' AND p.deleted_at IS NOT NULL))
      AND (v_search IS NULL
           OR p.full_name ILIKE '%' || v_search || '%'
           OR COALESCE(u.email, '') ILIKE '%' || v_search || '%'
           OR (length(v_digits) >= 6
               AND regexp_replace(COALESCE(p.phone, ''), '\D', '', 'g') LIKE '%' || v_digits || '%'))
  ), filtered AS (
    SELECT * FROM base b
    WHERE p_with_reports IS NULL OR (b.x_reports > 0) = p_with_reports
  )
  SELECT f.id, f.full_name, f.email, public.admin_mask_phone(f.phone), f.avatar_url,
         f.created_at, f.last_sign_in_at, f.deleted_at,
         (SELECT count(*)::integer FROM job_requests jr WHERE jr.client_id = f.id),
         (SELECT count(*)::integer FROM job_requests jr WHERE jr.client_id = f.id
            AND jr.status IN ('open', 'confirmed', 'awaiting_confirmation')),
         (SELECT round(avg(r.stars)::numeric, 2) FROM ratings r WHERE r.ratee_id = f.id),
         (SELECT count(*)::integer FROM ratings r WHERE r.ratee_id = f.id),
         f.x_reports,
         (count(*) OVER ())::integer
  FROM filtered f
  ORDER BY f.created_at DESC
  LIMIT  LEAST(GREATEST(COALESCE(p_limit, 30), 1), 100)
  OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.admin_list_clients(text, text, boolean, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_clients(text, text, boolean, integer, integer) TO authenticated, service_role;
