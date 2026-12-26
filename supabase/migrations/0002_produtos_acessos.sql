-- CRM multi-produto. Rode UMA vez, DEPOIS do 01_schema.sql.
-- Está numa transação: se algo falhar, nada é aplicado.
begin;

create table public.produtos (
  id text primary key,
  nome text not null,
  logo text,            -- caminho do PNG, ex.: logos/racon.png
  ordem int not null
);
insert into public.produtos (id, nome, ordem) values
  ('consorcio','Racon Consórcios',1),
  ('seguros','Racon Seguros',2),
  ('beneficios','Steurer VR',3),
  ('investimentos','Investimentos',4);

-- quais produtos cada funcionário acessa (gestor acessa todos)
create table public.usuario_produtos (
  user_id uuid references public.profiles(id) on delete cascade,
  produto text references public.produtos(id),
  primary key (user_id, produto)
);

alter table public.lead_produtos drop constraint lead_produtos_produto_check;
alter table public.lead_produtos
  add constraint lead_produtos_produto_fk foreign key (produto) references public.produtos(id);

-- ========== FUNÇÕES ==========
create function public.tem_produto(p text) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.usuario_ativo() and (public.eh_gestor() or exists (
    select 1 from public.usuario_produtos where user_id = auth.uid() and produto = p));
$$;

-- funcionário: lead é dele E (tem card liberado, ou ainda não tem card)
create function public.pode_lead(p_lead uuid, p_dono uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select public.usuario_ativo() and (public.eh_gestor() or (p_dono = auth.uid() and (
    not exists (select 1 from public.lead_produtos where lead_id = p_lead)
    or exists (select 1 from public.lead_produtos
               where lead_id = p_lead and public.tem_produto(produto)))));
$$;

-- impede excluir um lead que tem produto que a pessoa nem enxerga
create function public.tem_card_bloqueado(p_lead uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.lead_produtos
                 where lead_id = p_lead and not public.tem_produto(produto));
$$;

create or replace function public.pode_ver_lead(p_lead uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.leads
                 where id = p_lead and public.pode_lead(id, consultor_id));
$$;

-- ========== POLÍTICAS ==========
drop policy leads_acesso on public.leads;
create policy leads_ver on public.leads for select to authenticated
  using (public.pode_lead(id, consultor_id));
create policy leads_criar on public.leads for insert to authenticated
  with check (public.usuario_ativo() and (public.eh_gestor() or consultor_id = auth.uid()));
create policy leads_editar on public.leads for update to authenticated
  using (public.pode_lead(id, consultor_id))
  with check (public.eh_gestor() or consultor_id = auth.uid());
create policy leads_excluir on public.leads for delete to authenticated
  using (public.pode_lead(id, consultor_id) and not public.tem_card_bloqueado(id));

drop policy produtos_acesso on public.lead_produtos;
create policy cards_acesso on public.lead_produtos for all to authenticated
  using (public.pode_ver_lead(lead_id) and public.tem_produto(produto))
  with check (public.pode_ver_lead(lead_id) and public.tem_produto(produto));

drop policy simulacoes_acesso on public.simulacoes;
create policy simulacoes_acesso on public.simulacoes for all to authenticated
  using (public.pode_ver_lead(lead_id) and public.tem_produto('consorcio'))
  with check (public.pode_ver_lead(lead_id) and public.tem_produto('consorcio'));

-- histórico ligado a um card só aparece pra quem enxerga o card
drop policy interacoes_ver on public.interacoes;
create policy interacoes_ver on public.interacoes for select to authenticated
  using (public.pode_ver_lead(lead_id) and (lead_produto_id is null or exists (
    select 1 from public.lead_produtos c where c.id = lead_produto_id)));
drop policy interacoes_criar on public.interacoes;
create policy interacoes_criar on public.interacoes for insert to authenticated
  with check (public.pode_ver_lead(lead_id) and autor_id = auth.uid()
    and (lead_produto_id is null or exists (
      select 1 from public.lead_produtos c where c.id = lead_produto_id)));

revoke all on public.produtos, public.usuario_produtos from anon, authenticated;
grant select on public.produtos to authenticated;
grant select, insert, delete on public.usuario_produtos to authenticated;
alter table public.produtos enable row level security;
alter table public.usuario_produtos enable row level security;

create policy produtos_ver on public.produtos for select to authenticated
  using (public.tem_produto(id));
create policy acessos_ver on public.usuario_produtos for select to authenticated
  using (user_id = auth.uid() or public.eh_gestor());
create policy acessos_dar on public.usuario_produtos for insert to authenticated
  with check (public.eh_gestor());
create policy acessos_tirar on public.usuario_produtos for delete to authenticated
  using (public.eh_gestor());

commit;
