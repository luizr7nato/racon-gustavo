# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

**Site (`index.html`):** pessoa física que chega pelo Instagram (@racon.steurer) e ainda não conhece bem consórcio. Quer entender como funciona e se cabe no bolso antes de falar com alguém. Tarefa: entender e pedir uma simulação ao Gustavo pelo WhatsApp.

**CRM (`crm.html`):** gestor e consultores ("Funcionários" na interface), todos no dia a dia, tanto no celular quanto no computador. Nenhum dos dois aparelhos é secundário.
- **Consultor:** cuida dos próprios leads, só nos produtos liberados para ele.
- **Gestor:** vê todos os leads e produtos, além de Painel, Carteira e Funcionários.

## Product Purpose

O site explica o consórcio de imóveis e veículos e transforma o interesse em uma conversa no WhatsApp com o Gustavo. O CRM organiza o que vem depois: leads, funil por produto, próxima ação, histórico e acessos da equipe.

**Sucesso do site:** mais pedidos de simulação pelo WhatsApp, vindos de pessoas mais preparadas e já filtradas: que entenderam o básico do consórcio antes de chamar o Gustavo. Meta numérica: em aberto.

## Positioning

Gustavo Steurer é representante oficial exclusivo Racon, em Ponta Grossa (PR). Confirmado como fato; pode continuar no site.

Diferencial: ser o único representante Racon em Ponta Grossa. Ainda não confirmado (2026-12-26); confirmar com o Gustavo ou a Racon antes de publicar "único" no site.

## Operating Context

- Caminho do visitante: Instagram, site, formulário de simulação, WhatsApp com mensagem pronta. O formulário não grava lead no CRM.
- Leads entram no CRM por cadastro manual ou importação de planilha (.xlsx, .xls, .csv).
- O contato com o lead acontece no WhatsApp, aberto a partir da ficha no CRM.
- O repositório tem configuração para Cloudflare (`wrangler.jsonc`, `_headers`), mas o README ainda cita GitHub Pages. Hospedagem oficial: a confirmar.

## Capabilities and Constraints

**Site:** explicação do consórcio, pedido de simulação, calculadora de lance, lista de preparo e perguntas comuns. O site não calcula a parcela; quem calcula é o Gustavo. Os avisos atuais (contemplação sem data garantida, custos além da parcela, "não é o site oficial da Racon") não são obrigatórios: podem ser alterados ou removidos.

**CRM:**
- Quadro por produto: Racon Consórcios, Racon Seguros, Steurer VR e Investimentos. O site público só fala de consórcio.
- Etapas: Novo, Contato feito, Simulação enviada, Negociação, Fechado, Perdido.
- Um lead pode ter vários produtos; cada produto é um card. Card em aberto sem movimento há mais de 3 dias aparece como parado.
- Simulação simplificada, sem reajuste nem seguro. É estimativa de exemplo.
- Carteira só para o gestor, com documento mascarado (2 últimos dígitos).
- Sugestão de mensagem e resumo por IA aparecem desativados: ainda não existem.

**Dados:** as permissões são garantidas no banco (RLS), não só na tela. Histórico não se edita. Não anotar CPF nem dados sensíveis no histórico. Dados de clientes não vão para o repositório.

**Técnica:** hoje são páginas HTML estáticas, sem build, com Supabase. É o estado atual, não uma restrição confirmada.

**Vocabulário:** consórcio, crédito, parcela, lance, contemplação, cota, grupo, carta, taxa de administração, fundo de reserva, lead, carteira.

## Brand Commitments

- Nomes: Gustavo Steurer, Racon Consórcios, Steurer VR.
- Logos Racon e Steurer são oficiais e não podem ser alterados: `logo-racon.png`, `logo-steurer.png` e as versões embutidas em `crm.html`.
- Idioma: português do Brasil.

## Evidence on Hand

- Imagens: `casa.jpg` e `carro.jpg`.
- Fatos sobre a Racon publicados no site: marca nascida em 1987 como Randon Consórcios, em Caxias do Sul; imóveis desde 1993; grupo Randoncorp. Vêm do texto atual, sem fonte no repositório.
- Contatos publicados: WhatsApp do Gustavo, @racon.steurer, @racon.consorcios e a Central de Relacionamento Racon.
- Não há foto do Gustavo, depoimentos, casos de clientes, número de contemplados nem taxas. Não inventar nenhum deles.

## Product Principles

1. Explicar antes de pedir: o visitante do Instagram ainda não domina o assunto.
2. O site termina em conversa com o Gustavo, não em autoatendimento.
3. Não prometer o que o consórcio não garante, como data de contemplação.
4. No CRM, celular e computador têm o mesmo peso: toda tarefa precisa funcionar bem nos dois.
5. Cada pessoa vê só o que o papel e os produtos dela permitem.

## Open Decisions

- Confirmar que o Gustavo é o único representante Racon em Ponta Grossa.
- Meta numérica de sucesso, hospedagem oficial e padrão de acessibilidade exigido.
