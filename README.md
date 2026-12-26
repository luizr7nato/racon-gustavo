# Racon Steurer — site e CRM

Site institucional e CRM interno (leads, kanban por produto, equipe e
acessos por produto) publicados como páginas estáticas no GitHub Pages,
com dados e autenticação no Supabase.

## Estrutura

| Arquivo / pasta | O que é |
| --- | --- |
| `index.html` | Landing page pública |
| `crm.html` | CRM (exige login) |
| `config.js` | URL do Supabase e chave pública (anon/publishable) |
| `casa.jpg`, `carro.jpg`, `logo-*.png` | Imagens e logos do site |
| `supabase/migrations/` | Estrutura do banco (tabelas, RLS, funções) — sem dados |
| `supabase/functions/admin-usuarios/` | Edge Function de gestão de usuários |

## Como rodar

É um site estático, sem build. Sirva a raiz do repositório com qualquer
servidor de arquivos, por exemplo:

```bash
python3 -m http.server 8000
# abra http://localhost:8000 (site) e http://localhost:8000/crm.html (CRM)
```

O CRM só funciona com um projeto Supabase configurado (abaixo) e um
usuário ativo criado nele.

## Supabase

1. Crie um projeto no Supabase.
2. Rode as migrations em ordem no SQL Editor:
   `supabase/migrations/0001_schema.sql` e depois
   `supabase/migrations/0002_produtos_acessos.sql`.
   Elas criam só estrutura (tabelas, políticas RLS e o catálogo de
   produtos); nenhum dado de cliente vai no repositório.
3. Crie o primeiro usuário em Authentication > Users e promova-o a
   gestor ativo na tabela `profiles` (instruções no fim da migration 0001).
4. Publique a Edge Function `admin-usuarios`
   (`supabase/functions/admin-usuarios/index.ts`).
5. Em `config.js`, coloque a URL do projeto e a chave
   anon/publishable (Project Settings > API).

## Chaves e segurança

- **Front-end:** só a URL do Supabase e a chave anon/publishable.
  Ela é pública por design; quem protege os dados é o RLS.
- **Nunca no front nem no repositório:** chave `service_role` /
  `sb_secret`, chave de API de IA (ex.: Gemini), senhas e tokens.
  Essas ficam só como secrets de Edge Function
  (Supabase > Edge Functions > Secrets) e são lidas no servidor com
  `Deno.env.get(...)`.
- A Edge Function `admin-usuarios` exige um usuário logado, ativo e
  com papel de gestor; a chave anon sozinha não basta.
- Dados de clientes, planilhas e backups não são versionados
  (ver `.gitignore`).
- Sem login, o RLS não libera leitura de nenhum dado do CRM.
