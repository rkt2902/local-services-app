# Email Worker da caixa de entrada

Recebe os emails de `suporte@projardim.pt` (Cloudflare Email Routing), reencaminha-os
para o Gmail como antes e grava uma cópia na caixa de entrada do painel
(`/admin/caixa-entrada`, migration 0086) pela Edge Function `inbox-ingest`.

Passo a passo em `servicesapp/docs/SETUP.md`, secção 11. Resumo, dentro desta pasta:

```bash
npm install
npx wrangler login
npx wrangler secret put INBOX_WEBHOOK_SECRET   # o mesmo valor do Supabase
npx wrangler deploy
```

Depois, na Cloudflare: Workers > projardim-inbox > Settings > Variables, criar
`FORWARD_TO` com o Gmail; e Email > Email Routing > Routing rules, mudar a regra de
`suporte@` de "Send to an email" para "Send to a Worker" > `projardim-inbox`.
