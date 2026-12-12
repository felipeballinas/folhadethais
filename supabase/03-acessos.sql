-- Migração 03: contador de acessos do site, lido só pelo editor-chefe.
-- Rode no SQL Editor do Supabase, uma vez. Pode rodar de novo sem estragar nada.
--
-- Sem dados pessoais: guarda só a página aberta, o site de onde o leitor veio,
-- se é celular ou computador e um código aleatório da aba (some ao fechar a aba),
-- para contar visitas. Sem IP, sem e-mail, sem nome de personagem pesquisado.

create table if not exists public.acessos (
  id bigint generated always as identity primary key,
  criado_em timestamptz not null default now(),
  rota text not null check (char_length(rota) between 1 and 120),
  origem text check (char_length(origem) <= 100),
  dispositivo text check (dispositivo in ('celular', 'computador')),
  sessao uuid not null
);
create index if not exists acessos_criado_em on public.acessos (criado_em);

alter table public.acessos enable row level security;
-- qualquer visitante registra o próprio acesso, só com a hora de agora
drop policy if exists "visitante registra acesso" on public.acessos;
create policy "visitante registra acesso" on public.acessos for insert to anon, authenticated
  with check (criado_em between now() - interval '1 minute' and now() + interval '1 minute');
-- sem policy de select/update/delete: ninguém lê as linhas; o chefe vê só o resumo abaixo.
-- shortcut: um robô pode inflar os números com inserts falsos; se acontecer, filtrar por sessão ou pôr limite por minuto.

-- Resumo para a Mesa do editor-chefe. Dias contados no horário de Brasília.
create or replace function public.resumo_acessos(dias int default 30) returns json
language plpgsql stable security definer set search_path = public as $$
declare
  ini timestamptz;
  hoje date := (now() at time zone 'America/Sao_Paulo')::date;
begin
  if not public.eh_chefe() then raise exception 'só o editor-chefe vê os acessos' using errcode = '42501'; end if;
  dias := least(greatest(coalesce(dias, 30), 1), 365);
  ini := ((hoje - (dias - 1))::timestamp at time zone 'America/Sao_Paulo');
  return json_build_object(
    'hoje', (select json_build_object('vistas', count(*), 'visitas', count(distinct sessao)) from acessos
             where criado_em >= (hoje::timestamp at time zone 'America/Sao_Paulo')),
    'periodo', (select json_build_object('vistas', count(*), 'visitas', count(distinct sessao)) from acessos where criado_em >= ini),
    'por_dia', (select coalesce(json_agg(json_build_object('dia', d.dia::date,'vistas', coalesce(a.vistas, 0), 'visitas', coalesce(a.visitas, 0)) order by d.dia), '[]')
                from generate_series(hoje - (dias - 1), hoje, interval '1 day') as d(dia)
                left join (select (criado_em at time zone 'America/Sao_Paulo')::date as dia, count(*) as vistas, count(distinct sessao) as visitas
                           from acessos where criado_em >= ini group by 1) a on a.dia = d.dia::date),
    'paginas', (select coalesce(json_agg(x), '[]') from (select rota, count(*) as vistas from acessos where criado_em >= ini
                group by rota order by 2 desc limit 10) x),
    'origens', (select coalesce(json_agg(x), '[]') from (select coalesce(origem, 'direto') as origem, count(distinct sessao) as visitas
                from acessos where criado_em >= ini group by 1 order by 2 desc limit 10) x),
    'dispositivos', (select coalesce(json_agg(x), '[]') from (select coalesce(dispositivo, '?') as dispositivo, count(distinct sessao) as visitas
                from acessos where criado_em >= ini group by 1 order by 2 desc) x)
  );
end $$;
revoke all on function public.resumo_acessos(int) from public, anon;
grant execute on function public.resumo_acessos(int) to authenticated;
