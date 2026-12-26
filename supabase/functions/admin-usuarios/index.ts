// Supabase Edge Function: admin-usuarios
// Gestão de contas da equipe (criar/excluir). Só gestor ativo, logado.
// Segredos vêm de Edge Function Secrets via Deno.env.get() — nunca do
// código nem do front-end. (Esta função não usa chave de IA/Gemini;
// se uma função futura usar, a chave segue o mesmo padrão: secret no
// Supabase, lida com Deno.env.get('GEMINI_API_KEY') só no servidor.)
import { createClient } from 'npm:@supabase/supabase-js@2.45.4';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};
const resp = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, 'Content-Type': 'application/json' },
  });

const PRODUTOS = ['consorcio', 'seguros', 'beneficios', 'investimentos'];

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return resp({ erro: 'Método inválido.' }, 405);

  const url = Deno.env.get('SUPABASE_URL');
  const anon = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceRole = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !anon || !serviceRole) return resp({ erro: 'Servidor mal configurado.' }, 500);

  // Exige JWT de usuário logado: sem token, ou só com a chave anon, não entra.
  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '').trim();
  if (!token || token === anon) return resp({ erro: 'Faça login.' }, 401);

  // "eu": age como quem chamou (RLS vale). "admin": só cria e apaga contas.
  const eu = createClient(url, anon, { global: { headers: { Authorization: `Bearer ${token}` } } });
  const admin = createClient(url, serviceRole);

  const { data: { user }, error: authErro } = await eu.auth.getUser(token);
  if (authErro || !user) return resp({ erro: 'Faça login.' }, 401);

  const { data: p, error: perfilErro } = await eu
    .from('profiles').select('papel, ativo').eq('id', user.id).single();
  if (perfilErro || !p?.ativo || p.papel !== 'gestor') {
    return resp({ erro: 'Só o gestor ativo pode fazer isso.' }, 403);
  }

  let b: Record<string, unknown>;
  try { b = await req.json(); } catch { return resp({ erro: 'JSON inválido.' }, 400); }

  if (b.acao === 'excluir') {
    if (typeof b.id !== 'string' || !b.id) return resp({ erro: 'Informe o usuário.' }, 400);
    if (b.id === user.id) return resp({ erro: 'Você não pode excluir a própria conta.' }, 400);
    const { error } = await admin.auth.admin.deleteUser(b.id);
    return error ? resp({ erro: error.message }, 400) : resp({ ok: true });
  }

  if (b.acao === 'criar') {
    const email = typeof b.email === 'string' ? b.email.trim() : '';
    const senha = typeof b.senha === 'string' ? b.senha : '';
    const nome = typeof b.nome === 'string' ? b.nome.trim() : '';
    if (!email.includes('@') || senha.length < 8) {
      return resp({ erro: 'E-mail válido e senha com 8+ caracteres.' }, 400);
    }
    const produtos = Array.isArray(b.produtos)
      ? [...new Set(b.produtos.filter((x): x is string =>
          typeof x === 'string' && PRODUTOS.includes(x)))]
      : [];

    const { data, error } = await admin.auth.admin.createUser({
      email, password: senha, email_confirm: true, user_metadata: { nome },
    });
    if (error) return resp({ erro: error.message }, 400);
    const id = data.user.id;

    let { error: falha } = await eu.from('profiles')
      .update({ papel: b.papel === 'gestor' ? 'gestor' : 'consultor', ativo: true })
      .eq('id', id);
    if (!falha && produtos.length) {
      ({ error: falha } = await eu.from('usuario_produtos')
        .insert(produtos.map((produto) => ({ user_id: id, produto }))));
    }
    if (falha) {
      await admin.auth.admin.deleteUser(id);
      return resp({ erro: falha.message }, 400);
    }
    return resp({ ok: true });
  }

  return resp({ erro: 'Ação inválida.' }, 400);
});
