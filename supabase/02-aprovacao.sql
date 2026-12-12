-- Migração 02: publicações passam pela aprovação do editor-chefe (coluna status).
-- Rode UMA vez no banco criado com a versão anterior do schema.sql.
-- Apaga e recria só as tabelas de matérias e anúncios, que ainda estavam vazias;
-- contas, perfis e a pasta de imagens ficam como estão.
drop table if exists public.materias, public.anuncios;

-- Folha de Thais · banco da Redação (Supabase)
-- Rode este arquivo inteiro uma vez no SQL Editor do projeto no Supabase.
-- Segurança: o site é público e a chave "anon" fica no código; quem protege os dados são as regras (RLS) abaixo.
--   · qualquer visitante: só LÊ matérias e anúncios publicados;
--   · redator cadastrado e APROVADO: escreve e envia para revisão, tira do ar e envia imagens;
--     não consegue pôr nada no ar sozinho (editar algo publicado volta para revisão);
--   · editor-chefe (papel 'chefe'): aprova ou devolve publicações, aprova ou bloqueia redatores e apaga.
-- Situação (status) de cada publicação: revisao → publicada | devolvida (com nota) ; publicada → fora.
-- Cadastro novo entra como "pendente" e não escreve nada até ser aprovado.

-- ---------- perfis (1 por conta) ----------
create table if not exists public.perfis (
  id uuid primary key references auth.users (id) on delete cascade,
  nome text not null default '',
  email text not null default '',
  papel text not null default 'pendente' check (papel in ('pendente', 'redator', 'chefe', 'bloqueado')),
  criado_em timestamptz not null default now()
);

-- cria o perfil "pendente" sozinho a cada cadastro
create or replace function public.novo_perfil() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.perfis (id, nome, email)
  values (new.id, left(coalesce(new.raw_user_meta_data ->> 'nome', ''), 60), coalesce(new.email, ''));
  return new;
end $$;
drop trigger if exists ao_cadastrar on auth.users;
create trigger ao_cadastrar after insert on auth.users for each row execute function public.novo_perfil();

-- funções de checagem (security definer evita recursão nas regras de perfis)
create or replace function public.eh_redator() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfis where id = auth.uid() and papel in ('redator', 'chefe'));
$$;
create or replace function public.eh_chefe() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.perfis where id = auth.uid() and papel = 'chefe');
$$;

alter table public.perfis enable row level security;
drop policy if exists "ver o próprio perfil ou chefe vê todos" on public.perfis;
create policy "ver o próprio perfil ou chefe vê todos" on public.perfis
  for select using (id = auth.uid() or public.eh_chefe());
drop policy if exists "só o chefe muda papéis" on public.perfis;
create policy "só o chefe muda papéis" on public.perfis
  for update using (public.eh_chefe()) with check (public.eh_chefe());
-- sem policy de insert/delete: perfis só nascem pelo gatilho e morrem com a conta.
-- o chefe não pode rebaixar a si mesmo por engano pela tela (a tela não oferece), e nenhum redator muda o próprio papel.

-- ---------- matérias ----------
create table if not exists public.materias (
  id text primary key check (id ~ '^[a-z0-9-]{1,70}$'),
  titulo text not null check (char_length(titulo) between 1 and 140),
  chapeu text not null default '' check (char_length(chapeu) <= 60),
  autor text not null default '' check (char_length(autor) <= 60),
  data date not null default current_date,
  resumo text not null default '' check (char_length(resumo) <= 400),
  imagem text not null default '' check (imagem = '' or imagem like 'https://%'),
  corpo text not null default '' check (char_length(corpo) <= 200000),
  status text not null default 'revisao' check (status in ('revisao', 'publicada', 'devolvida', 'fora')),
  nota text not null default '' check (char_length(nota) <= 500),
  criado_por uuid references auth.users (id) default auth.uid(),
  atualizado_em timestamptz not null default now()
);
alter table public.materias enable row level security;
drop policy if exists "público lê publicadas" on public.materias;
create policy "público lê publicadas" on public.materias for select using (status = 'publicada' or public.eh_redator());
drop policy if exists "redator cria" on public.materias;
create policy "redator cria" on public.materias for insert
  with check (public.eh_redator() and (status = 'revisao' or public.eh_chefe()));
drop policy if exists "redator edita" on public.materias;
create policy "redator edita" on public.materias for update using (public.eh_redator())
  with check (public.eh_redator() and (status in ('revisao', 'fora') or public.eh_chefe()));
drop policy if exists "chefe apaga" on public.materias;
create policy "chefe apaga" on public.materias for delete using (public.eh_chefe());

-- ---------- anúncios ----------
create table if not exists public.anuncios (
  id text primary key check (id ~ '^[a-z0-9-]{1,70}$'),
  titulo text not null check (char_length(titulo) between 1 and 60),
  chapeu text not null default '' check (char_length(chapeu) <= 40),
  texto text not null default '' check (char_length(texto) <= 160),
  link text not null default '' check (link = '' or link like 'https://%'),
  imagem text not null default '' check (imagem = '' or imagem like 'https://%'),
  inicio date,
  fim date,
  status text not null default 'revisao' check (status in ('revisao', 'publicada', 'devolvida', 'fora')),
  nota text not null default '' check (char_length(nota) <= 500),
  criado_por uuid references auth.users (id) default auth.uid(),
  atualizado_em timestamptz not null default now(),
  check (inicio is null or fim is null or fim >= inicio)
);
alter table public.anuncios enable row level security;
drop policy if exists "público lê publicados" on public.anuncios;
create policy "público lê publicados" on public.anuncios for select using (status = 'publicada' or public.eh_redator());
drop policy if exists "redator cria" on public.anuncios;
create policy "redator cria" on public.anuncios for insert
  with check (public.eh_redator() and (status = 'revisao' or public.eh_chefe()));
drop policy if exists "redator edita" on public.anuncios;
create policy "redator edita" on public.anuncios for update using (public.eh_redator())
  with check (public.eh_redator() and (status in ('revisao', 'fora') or public.eh_chefe()));
drop policy if exists "chefe apaga" on public.anuncios;
create policy "chefe apaga" on public.anuncios for delete using (public.eh_chefe());

-- ---------- imagens (Storage) ----------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('imagens', 'imagens', true, 2097152, array['image/png', 'image/jpeg', 'image/webp', 'image/gif'])
on conflict (id) do update set public = true, file_size_limit = 2097152,
  allowed_mime_types = array['image/png', 'image/jpeg', 'image/webp', 'image/gif'];
drop policy if exists "redator envia imagens" on storage.objects;
create policy "redator envia imagens" on storage.objects
  for insert to authenticated with check (bucket_id = 'imagens' and public.eh_redator());
-- leitura das imagens é pública pelo link (bucket público); ninguém lista nem apaga pela tela.
