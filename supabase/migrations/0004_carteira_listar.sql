-- Aba Carteira do CRM: clientes e cotas, só para o gestor.
-- Depende do schema privado "carteira" (criado direto no banco, fora do repositório).
-- O schema continua sem acesso direto; o documento sai mascarado, só com os 2 últimos dígitos.
begin;

create or replace function public.carteira_listar() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.eh_gestor() then
    raise exception 'Só o gestor pode ver a carteira.' using errcode = '42501';
  end if;
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
      'nome', k.nome,
      'tipo', k.tipo_pessoa,
      'doc_final', case when k.documento_enc is not null
        then right(regexp_replace(carteira.dec(k.documento_enc), '\D', '', 'g'), 2) end,
      'obs', k.observacao,
      'cotas', (select coalesce(jsonb_agg(jsonb_build_object(
          'bem', c.bem, 'valor', c.valor_carta, 'grupo', c.grupo,
          'numeros', c.cotas, 'qtd', c.qtd_cotas, 'obs', c.observacao) order by c.id), '[]'::jsonb)
        from carteira.cotas c where c.cliente_id = k.id)
    ) order by k.nome), '[]'::jsonb)
    from carteira.clientes k);
end $$;

revoke execute on function public.carteira_listar() from public, anon;
grant execute on function public.carteira_listar() to authenticated;

commit;
