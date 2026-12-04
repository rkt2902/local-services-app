// Email Worker da Cloudflare para suporte@projardim.pt (caixa de entrada do
// painel, migration 0086).
//
// 1. Reencaminha sempre o email para FORWARD_TO (o Gmail), como a regra de
//    Email Routing fazia até aqui. Isto vem primeiro: se o resto falhar, o
//    email está no Gmail.
// 2. Lê o email (postal-mime) e manda remetente, assunto, texto e nomes dos
//    anexos à Edge Function `inbox-ingest` do Supabase, com o segredo em
//    x-inbox-secret. Os anexos não saem daqui: só o nome, o tipo e o tamanho.
//
// Variáveis (wrangler.toml [vars] ou no painel da Cloudflare):
//   FORWARD_TO    — email do Gmail, tem de estar verificado em Email Routing
//                   > Destination addresses
//   INGEST_URL    — https://<projeto>.supabase.co/functions/v1/inbox-ingest
// Segredo: wrangler secret put INBOX_WEBHOOK_SECRET (o mesmo do Supabase).

import PostalMime from "postal-mime";

export default {
  async email(message, env, ctx) {
    if (env.FORWARD_TO) {
      try {
        await message.forward(env.FORWARD_TO);
      } catch (e) {
        console.error("forward", e);
      }
    }

    try {
      const raw = await new Response(message.raw).arrayBuffer();
      const parsed = await PostalMime.parse(raw);
      const payload = {
        messageId: parsed.messageId ?? message.headers.get("message-id") ?? "",
        from: {
          address: parsed.from?.address ?? message.from,
          name: parsed.from?.name ?? "",
        },
        to: message.to,
        subject: parsed.subject ?? "",
        text: parsed.text ?? "",
        html: parsed.text ? "" : (parsed.html ?? ""),
        date: parsed.date ?? new Date().toISOString(),
        attachments: (parsed.attachments ?? []).map((a) => ({
          filename: a.filename ?? "anexo",
          mimeType: a.mimeType ?? "",
          size: typeof a.content === "string" ? a.content.length : (a.content?.byteLength ?? 0),
        })),
      };
      const res = await fetch(env.INGEST_URL, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-inbox-secret": env.INBOX_WEBHOOK_SECRET,
        },
        body: JSON.stringify(payload),
      });
      if (!res.ok) console.error("inbox-ingest", res.status, await res.text());
    } catch (e) {
      console.error("parse/ingest", e);
    }
  },
};
