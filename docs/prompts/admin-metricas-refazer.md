# Admin > Métricas: refazer com as regras atuais

## Problemas
- Seção "Ação Fundadores" usa o modelo antigo: "/ 100", "Lote atual", "Vendas por lote" (3 lotes 20/40/40 a R$ 497, tabela `fundadores_lotes`). Hoje são **30 vagas Prime Fundador a R$ 597/ano (6x R$ 99,50)**, sem lotes e sem sorteio.
- Os números precisam bater com Admin > Acesso e com o site: usar a fonte única `metricas_clube()` e `contar_vagas()`, excluindo `is_teste`.
- Faltam as origens novas (vsl, indicação, link da lista, link Prime) e o funil da VSL.

## Nova estrutura (mesmo filtro de período no topo; contas de teste sempre fora)
1. **Visão geral (cards):** Membros aprovados (Free x Prime) · Vagas Free x/70 · Vagas Fundador x/30 · Receita Prime no período · Na lista de espera.
2. **Prime Fundador** (no lugar de "Ação Fundadores"):
   - Fundadores x/30 e vagas restantes.
   - Receita: soma do `valor_pago` dos `prime_links` usados + assinaturas com valor; se não houver valor, 597 por fundador.
   - Links Prime: gerados / usados / ativos sem uso (pagou e não ativou) / expirados.
   - Conversão Free → Prime (quantos Free viraram Prime no período).
   - Remover tudo de lote, sorteio e `fundadores_lotes`.
3. **Aquisição:** cadastros por origem (`site`, `vsl`, `link_lista`, `indicacao`, `link_pagamento`, `admin`), em barras, com % do total. Indicações: cadastradas, com 1ª viagem aprovada e pontos pagos.
4. **Funil da VSL** (se os eventos estiverem sendo gravados; se hoje são só `console.log`, criar tabela `vsl_eventos` (evento, sessao_id anônimo, origem da URL, created_at), com insert anônimo permitido só nesses eventos, e passar o VSLGate a gravar): visitas com play → 30s → 60s (liberou) → fim → clique Free → clique Prime → cadastros com `origem=vsl`.
5. **Pontos:** emitidos por tipo (viagens, boas-vindas, missões, indicação, check-in), resgatados, bloqueados em carência e saldo total em circulação. Mostrar só pontos; nada de valor interno do ponto.
6. **Engajamento:** emissões enviadas/aprovadas (Free envia card), resgates por status, missões concluídas (destaque para a do Reels "Estou dentro"), check-ins/dia.

## Regras
- Uma função SQL por bloco (ex.: `metricas_prime()`, `metricas_aquisicao(p_inicio, p_fim)`, `metricas_vsl(...)`), SECURITY DEFINER com `is_admin()`, em vez de várias consultas soltas no front.
- Números formatados em pt-BR; carregando com skeleton; erro por bloco sem derrubar a página.
- Remover código morto de lotes do `AdminMetricas.jsx`.

`npm run build`, commit `feat: métricas do admin com regras atuais (30 fundadores, origens, funil VSL)` e push. Me diga as migrations.
