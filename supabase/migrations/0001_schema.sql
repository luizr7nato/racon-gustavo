-- CRM Racon Steurer (Ponta Grossa) · Etapa 1: banco + segurança
-- Rode UMA vez no Supabase: SQL Editor > New query > colar > Run

-- ========== TABELAS ==========

-- Equipe (complementa o auth.users). Todo usuário novo nasce INATIVO.
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nome text not null,
  papel text not null default 'consultor' check (papel in ('gestor','consultor')),
  ativo boolean not null default false,
  criado_em timestamptz not null default now()
);

-- O cliente (pessoa ou empresa)
create table public.leads (
  id uuid primary key default gen_random_uuid(),
  tipo_pessoa text not null default 'pf' check (tipo_pessoa in ('pf','pj')),
  nome text not null,              -- pessoa ou contato na empresa
  empresa text,
  cnpj text,
  whatsapp text not null,
  email text,
  origem text not null default 'whatsapp',
  consultor_id uuid default auth.uid() references public.profiles(id) on delete set null,
  criado_em timestamptz not null default now()
);

-- Um lead pode ter vários produtos. Cada linha é um CARD do kanban.
create table public.lead_produtos (
  id uuid primary key default gen_random_uuid(),
  lead_id uuid not null references public.leads(id) on delete cascade,
  produto text not null check (produto in ('consorcio','beneficios','investimentos')),
  status text not null default 'novo' check (status in
    ('novo','contato_feito','simulacao_enviada','negociacao','fechado','perdido')),
  interesse_ia text check (interesse_ia in ('frio','morno','quente')),
  proxima_acao text,
  proxima_acao_data date,
  movido_em timestamptz not null default now(),  -- última movimentação
  unique (lead_id, produto),
  unique (id, lead_id)
);

create table public.interacoes (
  id uuid primary key default gen_random_uuid(),
  lead_id uuid not null references public.leads(id) on delete cascade,
  lead_produto_id uuid,
  autor_id uuid default auth.uid() references public.profiles(id) on delete set null,
  tipo text not null default 'whatsapp'
    check (tipo in ('whatsapp','ligacao','email','reuniao','nota')),
  conteudo text not null,
  criado_em timestamptz not null default now(),
  foreign key (lead_produto_id, lead_id)
    references public.lead_produtos(id, lead_id) on delete cascade
);

-- Simulação SIMPLIFICADA (exemplo): sem reajuste nem seguro.
-- Parcela = crédito x (1 + taxa adm + fundo reserva) / prazo
create table public.simulacoes (
  id uuid primary key default gen_random_uuid(),
  lead_id uuid not null references public.leads(id) on delete cascade,
  bem text not null check (bem in ('imovel','veiculo')),
  credito numeric(12,2) not null check (credito > 0),
  prazo_meses int not null check (prazo_meses between 1 and 240),
  taxa_adm_pct numeric(5,2) not null check (taxa_adm_pct >= 0),
  fundo_reserva_pct numeric(5,2) not null default 0 check (fundo_reserva_pct >= 0),
  parcela numeric(12,2) generated always as (
    round(credito * (1 + (taxa_adm_pct + fundo_reserva_pct) / 100) / prazo_meses, 2)
  ) stored,
  criado_em timestamptz not null default now()
);

create index on public.leads (consultor_id);
create index on public.interacoes (lead_id, criado_em desc);
create index on public.simulacoes (lead_id);

-- ========== FUNÇÕES E GATILHOS ==========

create function public.usuario_ativo() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles
                 where id = auth.uid() and ativo);
$$;

create function public.eh_gestor() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles
                 where id = auth.uid() and ativo and papel = 'gestor');
$$;

create function public.pode_ver_lead(p_lead uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.usuario_ativo() and exists (
    select 1 from public.leads
    where id = p_lead and (consultor_id = auth.uid() or public.eh_gestor()));
$$;

-- cria o profile quando um usuário é criado no Auth
create function public.novo_usuario() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, nome)
  values (new.id, coalesce(new.raw_user_meta_data->>'nome', new.email));
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
for each row execute function public.novo_usuario();

-- mudou de coluna no kanban: zera o contador de "parado"
create function public.marcar_movimento() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.status is distinct from old.status then new.movido_em = now(); end if;
  return new;
end $$;

create trigger trg_status before update on public.lead_produtos
for each row execute function public.marcar_movimento();

-- registrou interação: também zera
create function public.marcar_interacao() returns trigger
language plpgsql set search_path = '' as $$
begin
  update public.lead_produtos set movido_em = now()
  where lead_id = new.lead_id
    and (new.lead_produto_id is null or id = new.lead_produto_id);
  return new;
end $$;

create trigger trg_interacao after insert on public.interacoes
for each row execute function public.marcar_interacao();

-- ========== DASHBOARD ==========

-- security_invoker: a view respeita o RLS de quem consulta
create view public.leads_parados with (security_invoker = true) as
select lp.id as card_id, l.id as lead_id, l.nome, l.consultor_id,
       lp.produto, lp.status, lp.movido_em
from public.lead_produtos lp
join public.leads l on l.id = lp.lead_id
where lp.status not in ('fechado','perdido')
  and lp.movido_em < now() - interval '3 days';

-- ========== PERMISSÕES + RLS ==========

revoke all on public.profiles, public.leads, public.lead_produtos,
  public.interacoes, public.simulacoes, public.leads_parados from anon, authenticated;

grant select, update on public.profiles to authenticated;
grant select, insert, update, delete on public.leads, public.lead_produtos,
  public.simulacoes to authenticated;
grant select, insert on public.interacoes to authenticated;  -- histórico não se edita
grant select on public.leads_parados to authenticated;

alter table public.profiles      enable row level security;
alter table public.leads         enable row level security;
alter table public.lead_produtos enable row level security;
alter table public.interacoes    enable row level security;
alter table public.simulacoes    enable row level security;

create policy perfil_ver on public.profiles for select to authenticated
  using (id = auth.uid() or public.eh_gestor());
create policy perfil_editar on public.profiles for update to authenticated
  using (public.eh_gestor()) with check (public.eh_gestor());

-- consultor: só os próprios. gestor: todos. Vale pra ler, criar, editar e excluir.
create policy leads_acesso on public.leads for all to authenticated
  using (public.usuario_ativo() and (consultor_id = auth.uid() or public.eh_gestor()))
  with check (public.usuario_ativo() and (consultor_id = auth.uid() or public.eh_gestor()));

create policy produtos_acesso on public.lead_produtos for all to authenticated
  using (public.pode_ver_lead(lead_id)) with check (public.pode_ver_lead(lead_id));

create policy simulacoes_acesso on public.simulacoes for all to authenticated
  using (public.pode_ver_lead(lead_id)) with check (public.pode_ver_lead(lead_id));

create policy interacoes_ver on public.interacoes for select to authenticated
  using (public.pode_ver_lead(lead_id));
create policy interacoes_criar on public.interacoes for insert to authenticated
  with check (public.pode_ver_lead(lead_id) and autor_id = auth.uid());

-- ========== DEPOIS: CRIAR O PRIMEIRO GESTOR ==========
-- 1. Authentication > Users > Add user
-- 2. Rode (sem os "--"), trocando o e-mail:
-- update public.profiles set papel = 'gestor', ativo = true
-- where id = (select id from auth.users where email = '<email-do-gestor>');
