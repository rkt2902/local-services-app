// Edge Function `inbox-ingest` — recebe do Email Worker da Cloudflare
// (servicesapp/cloudflare/inbox-worker) cada email que chega a
// suporte@projardim.pt e grava-o na caixa de entrada do painel
// (`inbox_ingest`, migration 0086). O Worker já reencaminhou o email para
// o Gmail antes de chamar isto: se falhar aqui, nada se perde.
//
// Deploy SEM verificação de JWT (quem chama é o Worker, não um utilizador):
//   supabase functions deploy inbox-ingest --no-verify-jwt
// Segredo (o mesmo valor no Worker):
//   supabase secrets set INBOX_WEBHOOK_SECRET=UM_SEGREDO_LONGO
// SUPABASE_URL e SUPABASE_SERVICE_ROLE_KEY já existem por defeito.

import { createClient } from "jsr:@supabase/supabase-js@2";

const secret = Deno.env.get("INBOX_WEBHOOK_SECRET") ?? "";
const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

function reply(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

/// Comparação em tempo constante do segredo.
function sameSecret(a: string, b: string): boolean {
  if (!a || a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

/// HTML para texto, para emails que só trazem HTML.
function htmlToText(html: string): string {
  return html
    .replace(/<(script|style)[\s\S]*?<\/\1>/gi, "")
    .replace(/<br\s*\/?>/gi, "\n")
    .replace(/<\/(p|div|li|tr|h[1-6])>/gi, "\n")
    .replace(/<[^>]+>/g, "")
    .replace(/&nbsp;/g, " ")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&amp;/g, "&")
    .replace(/\n{3,}/g, "\n\n")
    .trim();
}

interface IngestBody {
  messageId?: string;
  from?: { address?: string; name?: string };
  to?: string;
  subject?: string;
  text?: string;
  html?: string;
  date?: string;
  attachments?: { filename?: string; mimeType?: string; size?: number }[];
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return reply(405, { error: "method" });
  if (!secret || !sameSecret(req.headers.get("x-inbox-secret") ?? "", secret)) {
    return reply(401, { error: "secret" });
  }
  let body: IngestBody;
  try {
    body = await req.json();
  } catch {
    return reply(400, { error: "json" });
  }
  const text = (body.text ?? "").trim() || htmlToText(body.html ?? "");
  const attachments = (body.attachments ?? []).slice(0, 30).map((a) => ({
    filename: String(a.filename ?? "anexo").slice(0, 200),
    mime_type: String(a.mimeType ?? "").slice(0, 100),
    size: Number(a.size ?? 0) || 0,
  }));
  const date = body.date ? new Date(body.date) : new Date();

  const { data, error } = await supabase.rpc("inbox_ingest", {
    p_message_id: body.messageId ?? "",
    p_from_email: body.from?.address ?? "",
    p_from_name: body.from?.name ?? null,
    p_to_email: body.to ?? null,
    p_subject: body.subject ?? "",
    p_body_text: text,
    p_received_at: isNaN(date.getTime()) ? new Date().toISOString() : date.toISOString(),
    p_attachments: attachments,
  });
  if (error) {
    console.error("inbox_ingest", error.message);
    return reply(400, { error: error.message });
  }
  return reply(200, { id: data });
});
