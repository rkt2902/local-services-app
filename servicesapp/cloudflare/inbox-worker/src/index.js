// Email Worker da Cloudflare para suporte@projardim.pt (caixa de entrada do
// painel, migration 0086).
//
// 1. Lê o email em bruto para memória. message.raw é um stream que só se lê
//    uma vez, por isso lê-se antes de reencaminhar (como nos exemplos da
//    Cloudflare). Antes lia-se depois do forward e a leitura falhava, por
//    isso o Gmail recebia e o painel ficava vazio.
// 2. Reencaminha sempre o email para FORWARD_TO (o Gmail), como a regra de
//    Email Routing fazia até aqui, antes de qualquer outra coisa: se o resto
//    falhar, o email está no Gmail.
// 3. Interpreta o email (postal-mime) e manda remetente, assunto, texto e
//    nomes dos anexos à Edge Function `inbox-ingest` do Supabase, com o
//    segredo em x-inbox-secret. Os anexos não saem daqui: só o nome, o tipo
//    e o tamanho.
//
// Variáveis (wrangler.toml [vars] ou no painel da Cloudflare):
//   FORWARD_TO    — email do Gmail, tem de estar verificado em Email Routing
//                   > Destination addresses
//   INGEST_URL    — https://<projeto>.supabase.co/functions/v1/inbox-ingest
// Segredo: wrangler secret put INBOX_WEBHOOK_SECRET (o mesmo do Supabase).

import PostalMime from "postal-mime";

export default {
  async email(message, env, ctx) {
    let raw = null;
    try {
      raw = await new Response(message.raw).arrayBuffer();
    } catch (e) {
      console.error("raw", e);
    }

    if (env.FORWARD_TO) {
      try {
        await message.forward(env.FORWARD_TO);
      } catch (e) {
        console.error("forward", e);
      }
    } else {
      console.error("FORWARD_TO em falta: o email não foi para o Gmail");
    }

    if (!raw) return;
    if (!env.INGEST_URL || !env.INBOX_WEBHOOK_SECRET) {
      console.error("INGEST_URL ou INBOX_WEBHOOK_SECRET em falta");
      return;
    }

    try {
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
