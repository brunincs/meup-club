# Fix: "Ativar meu Prime" → column "starts_at" of relation "subscriptions" does not exist

## Causa
`resgatar_link_prime` (migration 258) faz um INSERT próprio em `subscriptions` com colunas que não existem: `starts_at`, `ends_at`, e talvez `origem` e `boas_vindas_creditado`. A tabela usa `started_at`, `current_period_start`, `current_period_end` (ver `ativar_prime` na migration 214). O prompt pedia para reutilizar a função oficial `ativar_prime`, não para duplicar a lógica.

## Correção (migration nova)
1. Conferir as colunas reais: `select column_name, data_type from information_schema.columns where table_name='subscriptions';` e a assinatura atual de `ativar_prime`.
2. Reescrever `resgatar_link_prime` para **chamar `ativar_prime(v_user_id, 'anual'::subscription_ciclo, 'link_pagamento', v_link.id::text, ...)`** em vez de inserir na mão. Garantir que `ativar_prime` já faça: assinatura, Fundador + número da vaga, aprovação do acesso e bônus pela regra nova (2.000 na hora + 3.000 bloqueados 7 dias até 30/11). Se ela ainda não fizer o bônus assim, ajustar dentro dela (uma fonte única), não no link.
3. Não creditar o bônus duas vezes (no link e no `ativar_prime`).
4. Manter: validação do token, marcação `usado`, idempotência, checagem de vagas.
5. Se outra função ativa também usar `starts_at`/`ends_at` em `subscriptions`, corrigir (`select proname from pg_proc where prosrc ilike '%starts_at%';`).

## Teste
Gerar link → logado com uma conta Free de teste → "Ativar meu Prime" → vira Prime Fundador, 2.000 disponíveis + 3.000 bloqueados, vaga +1 → reabrir o link = "já utilizado". Testar também deslogado: criar conta pelo link e voltar para ativar automaticamente. Depois desfazer o teste.
Commit `fix: link Prime usa ativar_prime` e push.
