// Edge Function `inbox-reply` — responde a um email da caixa de entrada do
// painel (/admin/caixa-entrada, migration 0086) pelo Brevo, de
// suporte@projardim.pt, na mesma conversa (In-Reply-To/References).
//
// A app manda { inboxId, text } com o JWT do admin. A função regista a
// resposta (`admin_inbox_reply_create` verifica admin + segundo fator e
// devolve destinatário, assunto e Message-ID original), envia e marca o
// resultado (`admin_inbox_reply_finish`, que também a junta ao caso).
//
// Deploy COM verificação de JWT (o normal):
//   supabase functions deploy inbox-reply
// Usa os mesmos segredos da `send-invite` (BREVO_API_KEY e opcionais).

import { createClient } from "jsr:@supabase/supabase-js@2";
import { brandedReplyHtml, brevoKey, corsHeaders, json, sendBrevo } from "../_shared/brevo.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { error: "Método não suportado." });

  const authHeader = req.headers.get("Authorization") ?? "";
  if (!authHeader.startsWith("Bearer ")) return json(401, { error: "Sem sessão." });

  let body: { inboxId?: string; text?: string };
  try {
    body = await req.json();
  } catch {
    return json(400, { error: "Pedido inválido." });
  }
  const inboxId = body.inboxId ?? "";
  const text = (body.text ?? "").trim();
  if (!inboxId || text.length < 2) return json(400, { error: "A resposta está vazia." });
  if (text.length > 20000) return json(400, { error: "A resposta é demasiado longa." });
  if (!brevoKey) {
    return json(503, {
      error: "O envio de emails ainda não está configurado (falta o BREVO_API_KEY).",
    });
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: authHeader } } },
  );

  const { data, error } = await supabase.rpc("admin_inbox_reply_create", {
    p_id: inboxId,
    p_body: text,
  });
  if (error) {
    return json(error.code === "42501" ? 403 : 400, { error: error.message });
  }
  const row = Array.isArray(data) ? data[0] : data;
  if (!row?.reply_id || !row?.to_email) {
    return json(500, { error: "Não foi possível registar a resposta." });
  }

  const headers: Record<string, string> = {};
  if (row.in_reply_to) {
    headers["In-Reply-To"] = row.in_reply_to;
    headers["References"] = row.in_reply_to;
  }
  const { ok, messageId, error: sendError } = await sendBrevo({
    toEmail: row.to_email,
    toName: row.to_name,
    subject: row.subject,
    // Desenho ProJardim (0088): o mesmo dos emails da conta e dos convites.
    html: brandedReplyHtml(text, text.split("\n")[0].slice(0, 120)),
    text,
    headers,
    tags: ["suporte"],
  });

  const { error: finishError } = await supabase.rpc("admin_inbox_reply_finish", {
    p_reply_id: row.reply_id,
    p_ok: ok,
    p_provider_message_id: messageId,
    p_error: sendError,
  });
  if (finishError) console.error("admin_inbox_reply_finish", finishError.message);

  if (!ok) return json(502, { id: row.reply_id, status: "failed", error: sendError });
  return json(200, { id: row.reply_id, status: "sent" });
});
