-- Tira de quem não fez login o EXECUTE das funções SECURITY DEFINER.
-- O acesso vinha do PUBLIC; revogar só do anon não teria efeito.
-- authenticated mantém o EXECUTE porque as políticas de RLS usam as funções.
-- novo_usuario() é só de trigger: ninguém precisa chamar direto.
begin;

revoke execute on function
  public.eh_gestor(), public.usuario_ativo(), public.tem_produto(text),
  public.pode_lead(uuid, uuid), public.pode_ver_lead(uuid),
  public.tem_card_bloqueado(uuid), public.novo_usuario()
from public, anon;

grant execute on function
  public.eh_gestor(), public.usuario_ativo(), public.tem_produto(text),
  public.pode_lead(uuid, uuid), public.pode_ver_lead(uuid),
  public.tem_card_bloqueado(uuid)
to authenticated;

commit;
