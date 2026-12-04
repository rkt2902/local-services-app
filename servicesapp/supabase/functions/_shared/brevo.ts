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

// ── Desenho ProJardim ────────────────────────────────────────────
// Mesmo aspeto dos emails da conta (supabase/templates/*.html): logótipo
// em texto, cartão branco com borda e rodapé com os contactos. Cores do
// design system (AppColors), escritas aqui porque o HTML do email não vê
// o tema da app.
const C = {
  primary: "#2E7D32",
  text: "#1A1C1A",
  muted: "#5F6B62",
  background: "#F6F8F6",
  surface: "#FFFFFF",
  divider: "#E6EBE7",
  quoteBar: "#C8D3CA",
};
const siteUrl = Deno.env.get("EMAIL_SITE_URL") ?? "https://projardim.pt";
const whatsApp = Deno.env.get("EMAIL_WHATSAPP") ?? "961 651 756";

function esc(text: string): string {
  return text
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

/// Resposta do suporte com o desenho ProJardim. O texto é o mesmo que vai
/// na versão só texto: parágrafos separados por linha em branco e, no fim,
/// a mensagem original citada com "> ", que fica num bloco cinzento.
export function brandedReplyHtml(text: string, preheader = ""): string {
  const lines = text.replaceAll("\r\n", "\n").split("\n");
  const quoteStart = lines.findIndex((l) => l.startsWith(">"));
  // A linha "A <data>, <quem> escreveu:" fica com a citação.
  let mainEnd = quoteStart;
  if (quoteStart > 0 && lines[quoteStart - 1].trim().endsWith("escreveu:")) {
    mainEnd = quoteStart - 1;
  }
  const main = (quoteStart < 0 ? lines : lines.slice(0, mainEnd)).join("\n").trim();
  const quoteIntro = quoteStart > 0 && mainEnd < quoteStart ? lines[mainEnd].trim() : "";
  const quoted = quoteStart < 0
    ? []
    : lines.slice(quoteStart).map((l) => l.replace(/^> ?/, ""));

  const paragraphs = main
    .split(/\n{2,}/)
    .map((p) =>
      `<p style="margin:0 0 14px;font-size:15px;line-height:1.6;color:${C.text};">` +
      `${esc(p).replaceAll("\n", "<br>")}</p>`
    )
    .join("");

  const quoteHtml = quoted.length === 0 ? "" :
    `<tr><td style="padding:8px 8px 0;">` +
    (quoteIntro
      ? `<div style="font-size:12px;line-height:1.5;color:${C.muted};margin:0 0 6px;">${esc(quoteIntro)}</div>`
      : "") +
    `<div style="border-left:3px solid ${C.quoteBar};padding:2px 0 2px 12px;` +
    `font-size:13px;line-height:1.5;color:${C.muted};">` +
    `${esc(quoted.join("\n")).replaceAll("\n", "<br>")}</div></td></tr>`;

  const site = esc(siteUrl);
  const siteLabel = esc(siteUrl.replace(/^https?:\/\//, "").replace(/\/+$/, ""));
  const mail = esc(replyTo);

  return `<!doctype html><html lang="pt-PT"><head><meta charset="utf-8">` +
    `<meta name="viewport" content="width=device-width,initial-scale=1"><title>ProJardim</title></head>` +
    `<body style="margin:0;padding:0;background:${C.background};">` +
    (preheader
      ? `<div style="display:none;max-height:0;overflow:hidden;">${esc(preheader)}</div>`
      : "") +
    `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:${C.background};">` +
    `<tr><td align="center" style="padding:32px 16px;">` +
    `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" ` +
    `style="max-width:560px;font-family:'Plus Jakarta Sans',Arial,Helvetica,sans-serif;color:${C.text};">` +
    `<tr><td style="padding:0 8px 16px;font-size:22px;font-weight:800;color:${C.primary};">` +
    `Pro<span style="color:${C.text};">Jardim</span></td></tr>` +
    `<tr><td style="background:${C.surface};border:1px solid ${C.divider};border-radius:16px;padding:28px 24px 14px;">` +
    `${paragraphs}</td></tr>` +
    quoteHtml +
    `<tr><td style="padding:16px 8px 0;font-size:12px;line-height:1.5;color:${C.muted};text-align:center;">` +
    `ProJardim, profissionais de confiança perto de si.<br>` +
    `<a href="${site}" style="color:${C.primary};text-decoration:none;">${siteLabel}</a> · ` +
    `<a href="mailto:${mail}" style="color:${C.primary};text-decoration:none;">${mail}</a> · ` +
    `WhatsApp ${esc(whatsApp)}</td></tr>` +
    `</table></td></tr></table></body></html>`;
}
