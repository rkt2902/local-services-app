// Envio pela API transacional do Brevo, partilhado por `send-invite`
// (convites, 0085) e `inbox-reply` (respostas da caixa de entrada, 0086).
// A chave fica só nos segredos do Supabase (BREVO_API_KEY).

export const brevoKey = Deno.env.get("BREVO_API_KEY") ?? "";
export const fromEmail = Deno.env.get("INVITE_FROM_EMAIL") ?? "suporte@projardim.pt";
export const fromName = Deno.env.get("INVITE_FROM_NAME") ?? "ProJardim";
export const replyTo = Deno.env.get("INVITE_REPLY_TO") ?? fromEmail;

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

export function json(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

export interface BrevoEmail {
  toEmail: string;
  toName?: string | null;
  subject: string;
  html: string;
  text: string;
  headers?: Record<string, string>;
  tags?: string[];
}

export interface BrevoResult {
  ok: boolean;
  messageId: string | null;
  error: string | null;
}

export async function sendBrevo(email: BrevoEmail): Promise<BrevoResult> {
  try {
    const res = await fetch("https://api.brevo.com/v3/smtp/email", {
      method: "POST",
      headers: {
        "api-key": brevoKey,
        "Content-Type": "application/json",
        "Accept": "application/json",
      },
      body: JSON.stringify({
        sender: { name: fromName, email: fromEmail },
        to: [{ email: email.toEmail, ...(email.toName ? { name: email.toName } : {}) }],
        replyTo: { email: replyTo, name: fromName },
        subject: email.subject,
        htmlContent: email.html,
        textContent: email.text,
        ...(email.headers ? { headers: email.headers } : {}),
        ...(email.tags ? { tags: email.tags } : {}),
      }),
    });
    const payload = await res.json().catch(() => ({}));
    if (res.ok) {
      return {
        ok: true,
        messageId: typeof payload.messageId === "string" ? payload.messageId : null,
        error: null,
      };
    }
    return {
      ok: false,
      messageId: null,
      error: `Brevo ${res.status}: ${payload.message ?? res.statusText}`,
    };
  } catch (e) {
    return {
      ok: false,
      messageId: null,
      error: `Sem ligação ao Brevo: ${e instanceof Error ? e.message : String(e)}`,
    };
  }
}

/// Texto simples para HTML (escapado, parágrafos e quebras de linha).
export function textToHtml(text: string): string {
  const esc = text
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
  const body = esc
    .split(/\n{2,}/)
    .map((p) => `<p style="margin:0 0 14px;">${p.replaceAll("\n", "<br>")}</p>`)
    .join("");
  return `<!doctype html><html lang="pt-PT"><head><meta charset="utf-8"></head>` +
    `<body style="margin:0;padding:16px;font-family:Arial,Helvetica,sans-serif;` +
    `font-size:15px;line-height:23px;color:#1A1C1A;">${body}</body></html>`;
}
