# ProJardim: configuração que só tu podes fazer

Guia único, por ordem. Cada passo tem o que fazer, como confirmar que ficou bem e a frase
para dizeres ao Claude quando acabares. Marca as caixas à medida que avanças.

Estado de partida (12/11/2026): **todas as migrations do repo estão aplicadas na BD viva**
(até à 0074, confirmado por ti a 12/11); código da versão web, do push FCM, do login
social, do painel `/admin` e do domínio por `--dart-define` já está no `main`. Nada daqui
mexe em código.

Ordem recomendada e porquê:

1. Cloudflare Pages e secrets do GitHub (o site fica online em projardim.pt)
2. Supabase: Site URL e Redirect URLs
3. Email: SMTP Brevo e template de recuperação com o código
4. Firebase e push
5. Domínio real (feito a 13/11: projardim.pt)
6. Testes manuais que ficaram pendentes
7. Login com Google e Facebook (depende do passo 2; pode ser feito logo a seguir)

Uma coisa que **não** é para fazer ainda, explicada no fim: os app links.

---

## 0. Antes de começar

- [ ] Ter à mão o `SUPABASE_URL` e a `SUPABASE_ANON_KEY` (os mesmos do
      `.vscode/launch.json`; também em Supabase > Project Settings > API).
- [ ] Ter o Flutter a correr no PC (`flutter doctor` sem erros em Android e Chrome).
- [ ] Supabase CLI (só para o passo 4): `npx supabase ...` ou, no Windows, Scoop
      ([instruções](https://supabase.com/docs/guides/cli)). `npm i -g supabase` não
      funciona. **Corre sempre os comandos
      `supabase` de dentro de `servicesapp/`**, nunca da raiz, senão cria uma pasta
      `supabase/` duplicada.

### 0.1 Migrations: todas aplicadas

A 13/11/2026 todas as migrations de `supabase/migrations/` estão aplicadas na BD viva,
da `0001` à `0076` (a `0050` não existe). A lista com o que cada uma faz está em
`supabase/migrations/README.md`. Os passos de aplicação e de teste de cada uma (antigos
0.1 a 0.17) saíram daqui; ficam no histórico do git se precisares deles.

Quando o Claude criar uma migration nova (a próxima é a `0077`): SQL Editor, colar o
ficheiro, correr, e dizer ao Claude "00xx aplicada". As migrations recentes podem
correr-se mais do que uma vez sem erro.

### 0.2 Acesso ao painel /admin

Feito a 23/10 (o `/admin` já funciona). Fica aqui para referência, por exemplo para dar
acesso a outra conta ou trocar de telemóvel.

Painel de administração em `https://<o teu site>/admin` (o mesmo link da app). A
segurança está toda na BD: só entra uma conta que esteja na tabela `admin_users` e que
tenha confirmado o código de uma app autenticadora nesta sessão.

- [ ] Supabase > Authentication > Users > **Add user > Create new user**: cria uma conta
      só para administrar (um email teu que não uses como cliente nem como jardineiro),
      com uma palavra-passe forte e "Auto Confirm User" ligado. Não entres com ela na
      app normal: não tem papel e a app pedia para escolher um.
- [ ] Supabase > Authentication > **Multi-Factor** (ou "Sign In / Providers" > MFA):
      confirma que o **TOTP (App Authenticator)** está ligado. Vem ligado por omissão.
- [ ] SQL Editor, com o email dessa conta:
      ```sql
      insert into public.admin_users (user_id)
      select id from auth.users where lower(email) = lower('O_TEU_EMAIL_DE_ADMIN')
      on conflict do nothing;
      ```
- [ ] Abre `/admin`, entra com essa conta e lê o código QR com o Google Authenticator
      (ou outra app autenticadora). A partir daí pede sempre o código de 6 dígitos.
- [ ] Testar:
  - No Perfil de um jardineiro de teste, a linha "Plano" mostra "Grátis · 0 de 5
    este mês".
  - No painel, "Jardineiros" > esse jardineiro > "Mudar plano" > Pro com 12 meses.
    A conta dele passa a mostrar "Pro · até ...".
  - Num jardineiro Grátis com 5 trabalhos aceites este mês, enviar outra proposta dá o
    aviso do limite.
  - Entrar em `/admin` com uma conta normal de cliente mostra "Sem acesso".

Se `/admin` mostrar "Sem acesso" (o ecrã diz com que email entraste): a sessão é a
mesma da app, por isso se já tinhas entrado como cliente ou jardineiro neste browser
estás nessa conta. Carrega em "Terminar sessão" e entra com a conta de admin. Para
confirmar no SQL Editor que a conta está mesmo na tabela:
```sql
select u.email, a.user_id is not null as e_admin
from auth.users u left join public.admin_users a on a.user_id = u.id
where lower(u.email) = lower('O_TEU_EMAIL_DE_ADMIN');
```
Se `e_admin` der `false` (ou não der linha nenhuma), volta a correr o `insert` acima
com o email certo. O QR só aparece depois deste passo.

Se perderes o telemóvel com a app autenticadora: Supabase > Authentication > Users >
a conta de admin > apagar o fator (MFA factors). Na entrada seguinte o painel mostra um
QR novo.

Para tirar o acesso a uma conta: `delete from public.admin_users where user_id = ...`.

**Diz ao Claude:** "admin configurado".

### 0.3 Dicas da época (0062)

As dicas saem uma vez por ano a cada cliente (outubro e fevereiro, às 10h). Para
desligar uma campanha: `update seasonal_campaigns set active = false where slug =
'preparar-inverno';` (ou `limpeza-terrenos`). O texto muda-se na mesma tabela.

---

## 1. Cloudflare Pages e deploy (à mão)

Detalhe em `docs/web.md`, secção 2. Desde 27/11 a web está no Cloudflare Pages, em
`https://projardim.pt` (antes estava no Netlify). O deploy só corre à mão (GitHub >
Actions > Deploy web > Run workflow).

### 1.1 Secrets no GitHub

- [ ] Cloudflare: My Profile > API Tokens > Create Custom Token, com **Account >
      Cloudflare Pages > Edit**, **Zone > DNS > Edit** e **Zone > Zone > Read** (zona
      `projardim.pt`). Copiar.
- [ ] Cloudflare: copiar o **Account ID** (página inicial da conta).
- [ ] GitHub: repo > Settings > Secrets and variables > Actions > **Secrets**, ter os 4:
  - [ ] `CLOUDFLARE_API_TOKEN`
  - [ ] `CLOUDFLARE_ACCOUNT_ID`
  - [ ] `SUPABASE_URL`
  - [ ] `SUPABASE_ANON_KEY`
- [ ] Apagar os secrets antigos `NETLIFY_AUTH_TOKEN` e `NETLIFY_SITE_ID`.
- [ ] Opcional, no separador **Variables** (não são secretas):
  - `APP_PUBLIC_URL`: por omissão `https://projardim.pt`. Se tiver o endereço do
    Netlify, apagar (o workflow ignora-o e avisa).
  - `SUPPORT_EMAIL`: o email que aparece em "Contacto e suporte".
  - Os Termos e a Política de Privacidade vêm com a app (`assets/legal/`) e abrem
    nos ecrãs `/termos` e `/privacidade`. Na web, projardim.pt/termos e
    projardim.pt/privacidade servem as páginas estáticas de `web/termos/` e
    `web/privacidade/`, geradas com `python3 tool/build_legal_pages.py` sempre que
    os textos mudarem (o CI falha se ficarem desatualizadas). São estes os links a
    pôr na Google Play, no Google Cloud e na Meta.

### 1.2 Primeiro deploy e domínio

- [ ] GitHub > Actions > Deploy web > Run workflow (ou o merge do PR que mexe no
      workflow). Cria o projeto `projardim` no Cloudflare Pages, liga `projardim.pt` e
      `www` e troca os registos DNS antigos do Netlify.
- [ ] Netlify: Domain management > remover `projardim.pt` do site (e, se quiser,
      apagar o site).

### Testar

- [ ] `https://projardim.pt` abre a app com cadeado; fazer login com uma conta de teste.
- [ ] Recarregar a página dentro de um ecrã interno (por exemplo um pedido). Tem de voltar
      ao mesmo ecrã, não dar 404.
- [ ] `https://projardim.pt/privacidade` e `/termos` abrem as páginas estáticas.
- [ ] iPhone: Safari > Partilhar > Adicionar ao ecrã principal. Abre em ecrã inteiro.
- [ ] No Profissional: Conta > cartão partilhável. O link tem de começar por
      `https://projardim.pt/w/` e abrir o cartão numa janela anónima.

**Diz ao Claude:** "Cloudflare Pages feito, o deploy ficou verde e projardim.pt abre."

---

## 2. Supabase: URLs de autenticação

Supabase > Authentication > URL Configuration.

- [ ] **Site URL**: `https://projardim.pt`
- [ ] **Redirect URLs**, adicionar:
  - `https://projardim.pt/**` e `https://www.projardim.pt/**`
  - `http://localhost:*/**` (para testar no PC com `flutter run -d chrome`)

A recuperação de senha e a confirmação de email são por código, não por link, mas o
login com Google e Facebook (passo 7) volta para estes endereços.

**Diz ao Claude:** "URLs do Supabase configurados."

---

## 3. Email: SMTP próprio (Brevo) e recuperação de senha

Sem SMTP próprio o Supabase só envia uns poucos emails por hora e só para membros da
equipa do projeto. Para utilizadores reais é obrigatório.

### 3.1 Brevo

- [ ] Criar conta grátis em brevo.com (300 emails por dia no plano grátis).
- [ ] Senders, Domains & Dedicated IPs > Senders > adicionar o remetente. Até haver
      domínio próprio, usa o teu Gmail como remetente (vai para spam mais vezes; melhora
      no passo 5 com o domínio autenticado).
- [ ] SMTP & API > SMTP > anotar **servidor** (`smtp-relay.brevo.com`), **porta** (587),
      **login** e gerar uma **SMTP key** (é a password).

### 3.2 Supabase

- [ ] Authentication > Emails > SMTP Settings > Enable Custom SMTP:
  - Sender email: o remetente do 3.1
  - Sender name: `ProJardim`
  - Host `smtp-relay.brevo.com`, porta `587`, username = login Brevo, password = SMTP key
- [ ] Authentication > Rate Limits: confirmar o limite de emails por hora (com SMTP
      próprio começa em 30 por hora; chega para testes, sobe quando houver utilizadores).
- [ ] Authentication > Providers > Email: confirmar que **Email OTP Length** é **6**
      (a app tem 6 caixas para o código).
- [ ] Authentication > Emails > Templates > **Reset Password**. A app usa o código de 6
      dígitos, não o link. Assunto e corpo estão em `supabase/templates/recovery.html` e
      `supabase/templates/subjects.json` (feito a 13/11, ver o README dessa pasta).

### Testar

Testa em projardim.pt (build de release), porque em debug a app aceita qualquer
código e o teste não prova nada.

- [ ] Login > "Esqueci-me da palavra-passe" > email de uma conta de teste.
- [ ] Chega um email do teu remetente com 6 dígitos (ver também o spam).
- [ ] Código certo deixa escolher password nova; login com a nova funciona.
- [ ] Código errado mostra erro, não avança.
- [ ] Em Brevo > Transactional > Logs aparece o envio.

**Diz ao Claude:** "SMTP Brevo ligado e o reset de senha por código funciona em release."

### 3.3 Confirmação de email por código

A app já trata isto: com a opção ligada, o registo pede o código de 6 dígitos que chega
por email antes de escolher o papel; quem tentar entrar sem ter confirmado recebe um
código novo e vai para o mesmo ecrã. Com a opção desligada tudo funciona como hoje.
Só liga depois de o 3.2 estar a funcionar (sem SMTP os emails não chegam).

- [ ] Authentication > Emails > Templates > **Confirm signup**: assunto e corpo em
      `supabase/templates/confirmation.html` e `subjects.json` (feito a 13/11).
- [ ] Authentication > Providers > Email > ligar **Confirm email** e guardar.

Os utilizadores que já existem não são afetados (a migration 0036 marcou-os todos como
confirmados).

### Testar (em projardim.pt)

- [ ] Registar uma conta nova com um email teu. A app mostra "Confirme o seu email" e
      chega um email com 6 dígitos.
- [ ] Código errado mostra erro; código certo leva a "Escolher papel" e depois ao início.
- [ ] Registar outra conta, fechar a app antes de pôr o código, voltar e fazer login com
      essa conta. Vai para o ecrã do código e chega um código novo.
- [ ] "Reenviar código" só fica ativo ao fim de 60 segundos e manda um email novo.
- [ ] Entrar com uma conta antiga continua igual.

**Diz ao Claude:** "Confirmação de email ligada, o registo com código funciona."

---

## 4. Firebase e notificações push

O código está feito (ver `docs/push_notifications.md` para como funciona). A migration
0041 já está aplicada, por isso o `pg_net` já está ativo. Falta: projeto Firebase, ficheiro
da app Android, deploy da Edge Function e 2 segredos no Vault.

Só Android. iOS precisa de Mac e de conta Apple Developer paga; quem tem iPhone usa a web,
onde o push está desligado (as notificações dentro da app continuam em tempo real).

### 4.1 Projeto Firebase

- [ ] console.firebase.google.com > Adicionar projeto `ProJardim` (Analytics pode ficar
      desligado).
- [ ] Adicionar app **Android**, package `pt.projardim.app`.
- [ ] Descarregar `google-services.json` para `servicesapp/android/app/google-services.json`.
      O ficheiro está no `.gitignore`, não vai para o GitHub.

### 4.2 Service account

- [ ] Firebase > Definições do projeto > Contas de serviço > **Gerar nova chave privada**.
- [ ] Guardar o JSON fora do repositório (por exemplo `Documentos/projardim-secrets/`).
      Nunca o commitar.

### 4.3 Edge Function

No terminal, dentro de `servicesapp/`:

```bash
supabase login
supabase link --project-ref twpflvcoyeiysnychkom
supabase secrets set FCM_SERVICE_ACCOUNT="$(cat CAMINHO/para/a-chave.json)"
supabase secrets set PUSH_WEBHOOK_SECRET=UM_SEGREDO_LONGO
supabase functions deploy send-push --no-verify-jwt
```

- [ ] `UM_SEGREDO_LONGO`: qualquer texto aleatório comprido. No Git Bash:
      `openssl rand -hex 32`. Guarda-o, vais usá-lo no 4.4.
- [ ] No Windows (PowerShell) o `$(cat ...)` não funciona. Usa o Git Bash, ou cola o
      conteúdo do JSON em Supabase > Edge Functions > Secrets > `FCM_SERVICE_ACCOUNT`.
- [ ] Supabase > Edge Functions mostra `send-push` como deployed.

### 4.4 Segredos no Vault (SQL Editor)

```sql
select vault.create_secret(
  'https://twpflvcoyeiysnychkom.supabase.co/functions/v1/send-push',
  'push_function_url');
select vault.create_secret('UM_SEGREDO_LONGO', 'push_webhook_secret');
```

- [ ] O segundo valor é exatamente o mesmo do 4.3.
- [ ] Se der erro de nome já existente, já tinhas criado antes; atualiza com
      `select vault.update_secret((select id from vault.secrets where name = 'push_webhook_secret'), 'UM_SEGREDO_LONGO');`
      (igual para `push_function_url`).

### Testar

- [ ] `flutter run` num telemóvel Android real (ou emulador com Google Play), login,
      aceitar a permissão de notificações.
- [ ] SQL Editor: `select user_id, platform, created_at from device_tokens;` mostra uma
      linha tua.
- [ ] Fechar a app (não só minimizar) e correr, com o teu id:
      ```sql
      insert into notifications (user_id, type, title, body)
      values ('<O_TEU_USER_ID>', 'job_reminder', 'Teste', 'Olá do ProJardim');
      ```
- [ ] O push chega. Tocar abre a app no ecrã certo.
- [ ] Teste real: com 2 contas, criar um pedido perto do jardineiro com a app dele
      fechada. Chega "novo pedido".
- [ ] Se não chegar: Supabase > Edge Functions > send-push > Logs, e
      `select * from net._http_response order by created desc limit 5;`

**Diz ao Claude:** "Push configurado. O teste por SQL chegou: sim/não. Logs: ..."

---

## 5. Domínio real (quando decidires comprar)

O domínio projardim.pt já existe (13/11) e serve o site desde 27/11 (passo 1.2).

### 5.1 Domínio

- [ ] Comprar o domínio (`.pt` num registrar como PTisp, Amen ou Dominios.pt).
- [ ] Feito a 13/11 (PTisp, DNS na Cloudflare). Desde 27/11 o site é servido pelo
      Cloudflare Pages (passo 1.2), não pelo Netlify.

### 5.2 Apontar a app para o domínio

- [ ] Supabase > Authentication > URL Configuration: **Site URL** passa a
      `https://<domínio>` e adicionar `https://<domínio>/**` às Redirect URLs (deixa a do
      netlify.app também).
- [ ] GitHub > Settings > Secrets and variables > Actions > Variables: criar
      `APP_PUBLIC_URL` = `https://<domínio>` (sem `/` no fim).
- [ ] No `.vscode/launch.json`, acrescentar aos `args` das configurações Android:
      `"--dart-define=APP_PUBLIC_URL=https://<domínio>"`. Assim o QR do cartão do
      jardineiro nas apps Android aponta para o site real (hoje aponta para o
      placeholder `projardim.pt`).
- [ ] Correr Actions > Deploy web > Run workflow.

### 5.3 Email com o domínio

- [ ] Criar a caixa de suporte (por exemplo Zoho Mail grátis, ou reencaminhamento grátis
      com ImprovMX para o teu Gmail).
- [ ] Brevo > Senders, Domains > Domains > adicionar o domínio e pôr no DNS os registos
      que o Brevo pede (DKIM, SPF, DMARC). Depois trocar o remetente no Supabase (3.2)
      para `nao-responder@<domínio>`.
- [ ] GitHub Variables: `SUPPORT_EMAIL` = `suporte@<domínio>`; no `launch.json`,
      `"--dart-define=SUPPORT_EMAIL=suporte@<domínio>"`.

### Testar

- [ ] `https://<domínio>` abre a app com cadeado.
- [ ] Cartão do jardineiro (web e Android): o link começa por `https://<domínio>/w/` e
      abre numa janela anónima.
- [ ] Conta > Contacto e suporte mostra o email novo.
- [ ] Reset de senha: o email chega do domínio novo e não vai para spam.

**Diz ao Claude:** "Domínio `<domínio>` ligado ao Cloudflare Pages, variáveis criadas. Agora
quero os app links." (é o próximo passo de código, ver abaixo).

### Fotos de perfil (avatar_url)

Já não precisa de nada. A app só mostra fotos que venham do Storage do próprio projeto
Supabase (`core/config/storage_urls.dart`), com base no `SUPABASE_URL`. Se um dia o
projeto mudar de URL, basta o `SUPABASE_URL` novo.

---

## 6. Testes manuais pendentes

Coisas que ficaram para testar num telemóvel real (o ambiente do Claude não tem Android).

- [ ] Android: mudar a foto de perfil (cliente e jardineiro). Aparece logo e depois de
      reabrir a app.
- [ ] Android: criar pedido com 2 fotos. O jardineiro vê as 2.
- [ ] Android: rodar o ecrã a meio de criar um pedido e a meio de editar o perfil. Nada
      se perde.
- [ ] Concluir no dia com foto (0046): antes do dia o botão não deixa; no dia deixa, com
      foto opcional; o cliente vê a foto.
- [ ] Lembretes (0046): no dia de um trabalho confirmado chega `job_reminder` de manhã.
- [ ] Pedido aberto com data fixa passada desaparece das oportunidades.
- [ ] Erros: password errada, email já registado, modo avião em vários ecrãs. Mensagens
      em português, sem textos técnicos.
- [ ] Faixa amarela e preta de overflow em alguma aba principal (Início, Pedidos,
      Trabalhos, Conta) num telemóvel pequeno? Se vires, screenshot e qual ecrã. Não
      consegui reproduzir o overflow de 3px sem dispositivo.

**Diz ao Claude:** a lista do que falhou, com screenshots.

---

## 7. Login com Google e Facebook

O código já está feito: botões "Continuar com Google" e "Continuar com Facebook" no
login e no registo, na web e nas apps. Quem entra pela primeira vez escolhe o papel e
escreve só o telemóvel (o nome já vem preenchido da conta e a foto é copiada para o
Storage). Enquanto um provider não estiver ligado no Supabase, o botão dele dá erro.
Nada disto precisa de migration.

Vais precisar do URL de callback do Supabase, que é sempre
`https://twpflvcoyeiysnychkom.supabase.co/auth/v1/callback` (também aparece em
Supabase > Authentication > Sign In / Providers, dentro do Google ou do Facebook, em
"Callback URL").

### 7.1 Supabase: Redirect URL das apps

- [ ] Supabase > Authentication > URL Configuration > Redirect URLs, adicionar
      `pt.projardim.app://login-callback` (é por aqui que o Android e o iPhone voltam à
      app). As da web já ficaram no passo 2.

### 7.2 Google

1. [ ] [console.cloud.google.com](https://console.cloud.google.com) > criar um projeto
       "ProJardim" (ou usar o do Firebase, se já o criaste no passo 4).
2. [ ] Google Auth Platform (ou APIs & Services > OAuth consent screen) > Get started:
       nome da app "ProJardim", email de suporte o teu, público **External**, contacto o
       teu email.
3. [ ] Em **Branding**, Authorized domains: `supabase.co` e `projardim.pt` (e o domínio
       real quando o tiveres). Não carregues logótipo por agora: com logótipo o Google
       pede verificação manual, que demora semanas.
4. [ ] Em **Data access**, deixa só os scopes por omissão (`email`, `profile`,
       `openid`). São os únicos que a app usa e não pedem verificação.
5. [ ] Em **Clients** > Create client > tipo **Web application**, nome "Supabase".
       Authorized redirect URIs: o URL de callback do Supabase (acima). Guarda o
       **Client ID** e o **Client secret**. Não é preciso criar clientes Android nem iOS:
       a app usa a página de login do Google no browser, o que serve para tudo.
6. [ ] Em **Audience**, carrega em **Publish app** (passa de Testing a In production).
       Sem isto só entram as contas que adicionares como test users.
7. [ ] Supabase > Authentication > Sign In / Providers > **Google**: ligar, colar o
       Client ID e o Client secret, guardar.

### 7.3 Facebook

1. [ ] [developers.facebook.com](https://developers.facebook.com) > My Apps > Create
       App. Caso de uso **Authenticate and request data from users with Facebook
       Login**, tipo **Consumer** se perguntar. Nome "ProJardim".
2. [ ] Use cases > Facebook Login > Customize > **Permissions**: confirmar que `email`
       e `public_profile` estão adicionadas (não precisam de revisão da Meta).
3. [ ] Use cases > Facebook Login > **Settings**: em Valid OAuth Redirect URIs pôr o URL
       de callback do Supabase. Guardar.
4. [ ] App settings > Basic: guardar o **App ID** e o **App Secret**. Preencher também
       Privacy Policy URL, User data deletion (pode ser um URL com instruções, por
       exemplo uma página que diga para usar Conta > Eliminar conta ou escrever para o
       suporte) e categoria. Sem isto a Meta não deixa pôr a app em Live.
5. [ ] Pôr a app em **Live** (interruptor App Mode no topo, ou Publish). Enquanto
       estiver em Development só entram as contas com papel na app (tu e os testers
       que adicionares em App roles).
6. [ ] Supabase > Authentication > Sign In / Providers > **Facebook**: ligar, App ID
       no campo Client ID, App Secret no Client Secret, guardar.

Nota: para pôr a app em Live a Meta pede uma página de Política de Privacidade real e a
verificação de negócio, que não aceita `netlify.app` e precisa de empresa ou atividade
registada com domínio próprio. Até lá deixa o Facebook em Development (só tu e os
testers em App roles) e liga só o Google.

### 7.4 Mostrar o botão do Facebook

O botão "Continuar com Facebook" está **escondido por omissão**, porque com a app da Meta
em Development quem não é tester recebe um erro. Quando a app estiver em Live:

- [ ] GitHub > Settings > Secrets and variables > Actions > **Variables** > New
      repository variable: `FACEBOOK_LOGIN_ENABLED` = `true`. Correr Actions > Deploy
      web > Run workflow.
- [ ] Nas apps (e para testares como tester antes do Live), juntar
      `--dart-define=FACEBOOK_LOGIN_ENABLED=true` aos `args` do `.vscode/launch.json`.

### 7.5 Google sem o endereço do Supabase (Android e web)

Com o login da 7.2, a página da Google diz "Continuar para
twpflvcoyeiysnychkom.supabase.co". Com estes passos a app faz o login Google ela
própria e só passa o resultado ao Supabase: no Android aparece a folha nativa com as
contas do telemóvel e "ProJardim"; na web aparece o botão oficial da Google e a
janela diz projardim.pt. É grátis. Enquanto não houver `GOOGLE_WEB_CLIENT_ID`, a app
continua no login antigo da 7.2, por isso dá para fazer isto quando quiseres.

1. [ ] Google Cloud > Clients > o cliente **Web application** da 7.2 > Authorized
       JavaScript origins: `https://projardim.pt`, `https://www.projardim.pt`, o
       endereço `https://projardim.pt` e, para testar no PC, `http://localhost:5000`. Guarda.
       Copia o **Client ID** deste cliente (acaba em `.apps.googleusercontent.com`;
       não é segredo).
2. [ ] Clients > Create client > tipo **Android**, nome "ProJardim Android", package
       `pt.projardim.app`, SHA-1 da **upload key** (`keytool -list -v -keystore
       C:\keys\<ficheiro>.jks -alias <alias>`). Cria um segundo cliente Android igual
       com o SHA-1 da chave de debug (`keytool -list -v -keystore
       %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android`)
       para testar com `flutter run`. Depois de ativar o Play App Signing, um terceiro
       com o SHA-1 que a Play mostra em Configuração > Integridade da app. Não há nada a
       copiar destes clientes: só têm de existir.
3. [ ] Supabase > Authentication > Sign In / Providers > Google: o Client ID da web já
       lá está, não muda nada. Deixa "Skip nonce check" desligado.
4. [ ] GitHub > Settings > Secrets and variables > Actions > **Variables**:
       `GOOGLE_WEB_CLIENT_ID` = o Client ID do passo 1. No `launch.json` e no comando
       do build de release Android, juntar
       `--dart-define=GOOGLE_WEB_CLIENT_ID=<Client ID>`.
5. [ ] (Opcional, grátis, demora uns dias) Google Auth Platform > **Branding**: logótipo,
       página inicial `https://projardim.pt`, Política `https://projardim.pt/privacidade`,
       Termos `https://projardim.pt/termos`, domínio autorizado `projardim.pt`
       (verificado no Google Search Console), e pedir a verificação da marca. Depois de
       aprovada, a Google mostra o nome e o logótipo do ProJardim em vez do domínio.

### Testar

- [ ] Web (projardim.pt): Continuar com Google, conta que nunca usaste na app. Vai
      para "Como quer usar a ProJardim?", com o nome já escrito e o campo do
      telemóvel vazio. Escolher papel, escrever o telemóvel, Continuar. Entra no início
      do papel e a foto da conta Google aparece no perfil.
- [ ] Repetir com o Facebook (na web e no Android), com o botão ligado (7.4).
- [ ] Android: Continuar com Google abre o browser e, depois de escolher a conta, volta
      sozinho à app já com sessão. Com a 7.5: abre a folha nativa do Android (sem
      browser e sem supabase.co) e entra logo.
- [ ] Web com a 7.5: o botão é o da Google ("Continuar com Google"); a janela diz
      projardim.pt e entra sem sair da página.
- [ ] Sair e voltar a entrar com o mesmo Google: vai direto para o início, sem pedir o
      papel outra vez.
- [ ] Conta antiga criada por email e password: entrar com o Google do mesmo email. Deve
      entrar na mesma conta (o Supabase junta as duas pelo email).
- [ ] Na web, se a foto não aparecer (o browser pode bloquear o download da foto do
      Facebook), a conta fica criada na mesma, sem foto. Diz-me se acontecer.
- [ ] Cancelar a meio (fechar a página do Google): a app fica no login, sem erro.

**Diz ao Claude:** "Google ligado (e Facebook: sim/não). Testei na web e no Android:
o que falhou foi ..."

---

## 8. Build de release Android (auditoria de 13/11)

- O build de release **falha** sem `android/key.properties` (de propósito: a Play recusa
  a chave de debug). Criar a upload key e o ficheiro como em
  `projardim/play-store/checklist-lancamento.md`.
- Sem `SUPABASE_URL` e `SUPABASE_ANON_KEY` a app abre só um ecrã "Build sem
  configuração". Passar também `APP_PUBLIC_URL` e `SUPPORT_EMAIL` (sem o primeiro, os
  links e o QR do cartão apontam para `projardim.pt`).
- **Crashlytics:** com o `google-services.json` presente, o Gradle aplica o plugin do
  Crashlytics e a app envia os erros não tratados **só em release**. Ativar no Firebase
  Console > Crashlytics (primeira vez: abrir a app de release, forçar um erro e esperar
  uns minutos). Se o Gradle disser que não encontra `com.google.firebase.crashlytics`
  3.0.4, muda a versão em `android/settings.gradle.kts` para a última de
  https://firebase.google.com/support/release-notes/android.
- A fonte Plus Jakarta Sans vem nos assets; a app já não a descarrega da Google.

### Testar

- [ ] `flutter build appbundle --release` sem `key.properties` falha com "Falta android/key.properties".
- [ ] Com tudo, o AAB instala e abre no onboarding; um erro forçado aparece no Crashlytics.

---

## 9. Backups

O plano Free do Supabase não deixa descarregar backups, por isso a action
`.github/workflows/backup-db.yml` faz um dump todos os dias às 04:15 UTC.

**Onde fica:** em GitHub > Actions > "Backup BD" > cada execução >
Artifacts, um ficheiro `projardim-AAAA-MM-DD.tar.gz.gpg`. Fica 30 dias e
depois apaga-se sozinho. Vai cifrado porque o repositório é público.

**Configurar (uma vez)**, em Settings > Secrets and variables > Actions >
New repository secret:

1. `SUPABASE_DB_URL`: Supabase > Connect > "Session pooler" (porta 5432),
   com a palavra-passe da BD no lugar de `[YOUR-PASSWORD]`. A "Direct
   connection" não funciona nos runners (só IPv6).
2. `BACKUP_PASSPHRASE`: uma frase longa só tua. Guarda-a também no gestor
   de passwords; sem ela os backups não abrem.

Depois, Actions > "Backup BD" > Run workflow faz o primeiro dump na hora
(e serve para qualquer dump avulso).

**Abrir um backup** (Linux, Mac ou Git Bash no Windows):

```bash
gpg --decrypt projardim-AAAA-MM-DD.tar.gz.gpg | tar xz
```

Ficam `roles.sql`, `schema.sql` e `data.sql`. Para restaurar numa BD nova,
aplicar por esta ordem com `psql`, com `session_replication_role = replica`
no `data.sql` para os triggers não dispararem.

**Copiar para fora do GitHub:** uma vez por mês, descarregar o mais recente
e guardá-lo noutro sítio (disco ou Google Drive), porque o GitHub só guarda
30 dias.

---

## 10. Convites por email no painel (`/admin/convites`, 0085)

Só funciona com o domínio `projardim.pt` ativo, o DNS na Cloudflare e o domínio
autenticado no Brevo (passo 5.3). Enquanto o domínio estiver em novo registo, o ecrã
abre e pré-visualiza, mas o envio falha.

- [ ] SQL Editor: correr a `0085_admin_invite_emails.sql` (depois da `0084`).
      Confirmar o cron: `SELECT jobname, schedule, active FROM cron.job WHERE jobname = 'admin-invites-purge';`
- [ ] Brevo > Senders, Domains & Dedicated IPs > Senders: adicionar
      `suporte@projardim.pt` como remetente (o domínio tem de aparecer como
      autenticado em Domains).
- [ ] Brevo > SMTP & API > API Keys > Generate a new API key (nome: `supabase-convites`).
      Copiar a chave (começa por `xkeysib-`). Não é a SMTP key do passo 3.
- [ ] No terminal, dentro de `servicesapp/`:

```bash
supabase secrets set BREVO_API_KEY=xkeysib-...
supabase functions deploy send-invite
```

      Opcionais (só se quiser mudar o que vem por omissão): `INVITE_FROM_EMAIL`
      (`suporte@projardim.pt`), `INVITE_FROM_NAME` (`ProJardim`), `INVITE_REPLY_TO`
      (igual ao remetente) e `INVITE_OPTOUT_URL` (`https://projardim.pt/sem-convites`).
      Esta função usa a verificação de JWT normal (sem `--no-verify-jwt`).
- [ ] Publicar a versão web nova (o link `/sem-convites` dos emails abre a app web).
- [ ] As respostas aos convites vão para `suporte@projardim.pt`, que reencaminha para o
      Gmail (Cloudflare Email Routing). Confirmar que o reencaminhamento voltou depois
      do novo registo do domínio.

### Testar

- [ ] `/admin/convites` > "Convite com design", o seu nome e um email seu > "Rever e
      enviar". Chega de `ProJardim <suporte@projardim.pt>` (ver também o spam) e aparece
      em Brevo > Transactional > Logs e no histórico como "Enviado".
- [ ] Repetir com "Convite só texto" e "Lembrete" para o mesmo email: os dois passam;
      o mesmo modelo outra vez no mesmo dia é recusado.
- [ ] No email, "Não quero receber mais emails" abre `/sem-convites`, confirmar mostra
      "Pedido registado"; no painel o histórico passa a "Não quer receber" e um envio
      novo para esse email é recusado.
- [ ] Responder ao email: a resposta chega ao Gmail.
- [ ] Sem o `BREVO_API_KEY` o painel diz que o envio não está configurado e nada fica
      no histórico.

**Diz ao Claude:** "Convites por email a funcionar."

---

## 11. Caixa de entrada no painel (`/admin/caixa-entrada`, 0086)

Depois da secção 10 (usa o mesmo `BREVO_API_KEY`) e com o domínio ativo e o Email
Routing da Cloudflare a reencaminhar `suporte@` para o Gmail.

- [ ] SQL Editor: correr a `0086_admin_inbox.sql` (depois da `0085`). Confirmar o cron:
      `SELECT jobname, schedule, active FROM cron.job WHERE jobname = 'admin-inbox-purge';`
- [ ] Gerar um segredo comprido (Git Bash: `openssl rand -hex 32`) e guardá-lo.
- [ ] No terminal, dentro de `servicesapp/`:

```bash
supabase secrets set INBOX_WEBHOOK_SECRET=O_SEGREDO
supabase functions deploy inbox-ingest --no-verify-jwt
supabase functions deploy inbox-reply
```

- [ ] Email Worker, dentro de `servicesapp/cloudflare/inbox-worker/` (Node instalado):

```bash
npm install
npx wrangler login            # conta Cloudflare do projeto, a que tem a zona projardim.pt
npx wrangler secret put INBOX_WEBHOOK_SECRET   # colar o mesmo segredo
npx wrangler deploy
```

- [ ] Cloudflare > Workers & Pages > `projardim-inbox` > Settings > Variables and
      Secrets > Add: `FORWARD_TO` = o Gmail que recebe hoje o suporte (tem de estar em
      Email Routing > Destination addresses, já está desde 13/11).
- [ ] Cloudflare > projardim.pt > Email > Email Routing > Routing rules > a regra de
      `suporte@projardim.pt` > Edit > Action "Send to a Worker" > `projardim-inbox`.
      (O Worker reencaminha para o Gmail primeiro, por isso o Gmail continua a receber
      tudo mesmo que o resto falhe.)

### Testar

- [ ] De outro email, escrever para suporte@projardim.pt com um anexo. Chega ao Gmail e,
      segundos depois, aparece em `/admin/caixa-entrada` como "Por ler", com o nome do
      anexo.
- [ ] Escrever do email de uma conta de teste: a ficha mostra "Cliente" ou
      "Profissional" e o botão abre a conta.
- [ ] "Abrir caso" cria o caso com o email de contacto; o email passa a mostrar "Caso #N".
- [ ] "Responder" chega ao remetente de suporte@projardim.pt, na mesma conversa, com o
      original citado; a resposta aparece na ficha e no caso.
- [ ] Arquivar tira-o da Entrada; "Marcar como por ler" volta a pôr a bolinha.
- [ ] Se o email não aparecer: Cloudflare > Workers > `projardim-inbox` > Logs, e
      Supabase > Edge Functions > `inbox-ingest` > Logs.
      - Nada nos logs do Worker: a regra de `suporte@` ainda está em "Send to an email"
        (o Gmail recebe na mesma, mas o painel não).
      - `inbox-ingest 401`: o segredo não é igual nos dois lados, ou a função foi
        publicada sem `--no-verify-jwt` (publicar outra vez com a flag).
      - `inbox-ingest 404`: a função não está publicada, ou o `INGEST_URL` está errado.

Desde 04/12 o Worker lê o email antes de o reencaminhar (o stream só se lê uma vez) e o
`wrangler.toml` tem `keep_vars = true`, para um `npx wrangler deploy` novo não apagar o
`FORWARD_TO`. Se o Worker já tinha sido publicado antes disto, publicar outra vez
(`git pull` e `npx wrangler deploy` dentro da pasta do Worker) e confirmar que o
`FORWARD_TO` continua lá.

**Diz ao Claude:** "Caixa de entrada a funcionar."

---

## Não ligar ainda

### App links (abrir `https://<domínio>/w/...` diretamente na app instalada)

Precisa do domínio final e da impressão digital SHA-256 da chave com que assinas a app
Android (para o ficheiro `/.well-known/assetlinks.json`). Hoje o link abre no browser, o
que já funciona. Pede ao Claude depois do passo 5.
