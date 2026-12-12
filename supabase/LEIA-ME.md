# Redação da Folha de Thais: configurar o Supabase

Telas: **`#entrar`** (login e cadastro), **`#redacao`** (escrever) e **`#aprovacao`** (mesa do editor-chefe).
Quem quiser escrever faz cadastro com e-mail e senha e espera o editor-chefe aprovar a conta.
O que um redator escreve vai para revisão e só entra no ar quando o editor-chefe aprovar.
Os dados ficam no Supabase (plano gratuito).

## 1. Criar o projeto (você faz, uma vez)

1. Crie a conta em https://supabase.com e clique em **New project**.
   - Região: **South America (São Paulo)**.
   - Anote a senha do banco num lugar seguro. O site não usa essa senha.
2. Abra **SQL Editor**, cole o conteúdo inteiro de `supabase/schema.sql` e clique em **Run**.
   Isso cria as tabelas, as regras de acesso e a pasta de imagens.
3. Em **Authentication → URL Configuration**:
   - **Site URL**: `https://felipeballinas.github.io/folhadethais/`
   - **Redirect URLs**: adicione `https://felipeballinas.github.io/folhadethais/**` e, para testar no PC, `http://localhost:8090/**`.
4. Em **Project Settings → API**, copie:
   - **Project URL** (algo como `https://abcdefgh.supabase.co`);
   - a chave **anon / public** (ou **publishable**).
   **Nunca** use nem envie a chave `service_role` / `secret`: ela ignora todas as regras.

## 2. Ligar o site ao banco

No `index.html`, procure `const SUPA = { url: '', chave: '' };` e preencha com os dois valores do passo 4.
A chave anon é pública por natureza: ela fica visível no código do site, e quem protege os dados são as regras do `schema.sql`.

## 3. Virar editor-chefe

1. Abra o site em `#entrar`, clique em **Quero escrever na Folha**, faça o seu cadastro e confirme pelo e-mail.
2. No **SQL Editor** do Supabase, rode (com o seu e-mail):

   ```sql
   update public.perfis set papel = 'chefe' where email = 'SEU-EMAIL-AQUI';
   ```

3. Entre em `#entrar`. Na **Mesa do editor-chefe** (`#aprovacao`) ficam a fila de aprovação e a lista **Cadastros e equipe**, onde aprova, bloqueia ou promove os outros redatores.

## 4. Ligar o contador de acessos

No **SQL Editor**, cole e rode `supabase/03-acessos.sql`. A partir daí o site no ar registra cada página aberta (sem dados pessoais) e a **Mesa do editor-chefe** mostra o painel **Acessos do site**. Só o editor-chefe vê os números.

## Quem pode o quê

| | Visitante | Cadastro pendente | Redator | Editor-chefe |
|---|---|---|---|---|
| Ler matérias e anúncios no ar | sim | sim | sim | sim |
| Escrever e enviar para revisão, tirar do ar | não | não | sim | sim |
| Pôr no ar (aprovar ou devolver com nota) | não | não | não | sim |
| Enviar imagens | não | não | sim | sim |
| Apagar de vez | não | não | não | sim |
| Aprovar e bloquear redatores | não | não | não | sim |

Essas regras valem no próprio banco. Ninguém consegue contorná-las mexendo no código da página.

## Bom saber

- Se o banco estiver fora do ar ou pausado (o plano gratuito pausa depois de cerca de 1 semana sem visitas), o site mostra o que houver em `data/materias.json` e `data/anuncios.json`. Para reativar, clique em **Restore** no painel.
- E-mails de confirmação e de "esqueci a senha" saem pelo serviço de e-mail do próprio Supabase. Ele tem limite baixo de envios por hora. Se a equipe crescer, configure um SMTP próprio em **Authentication → Emails**.
- O HTML das matérias passa por um filtro ao ser exibido: scripts, iframes e links `javascript:` são removidos.
