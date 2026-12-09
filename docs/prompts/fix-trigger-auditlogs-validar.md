# Causas encontradas (lendo a migration 265) — corrigir exatamente isto

## Bug 1: `validar_link_prime` → `record "v_link" has no field "bonus_imediato"` (página mostra "Link inválido")
`prime_links` não tem `bonus_imediato`/`bonus_lancamento`. No retorno, trocar por:
- `bonus_imediato`: `pontos_boas_vindas_prime` do `plano_config` (2000)
- `bonus_lancamento`: 3000 se `NOW() <= bonus_lancamento_prime_ate`, senão 0

## Bug 2: INSERT em `audit_logs` com colunas erradas derruba o trigger inteiro
`handle_new_user` (265) faz `INSERT INTO audit_logs (acao, user_id, detalhes)`, mas a tabela (migration 094) tem `action TEXT NOT NULL` e `entity_type TEXT NOT NULL` (a 263 só adicionou `acao`). Esse INSERT falha:
- **no caminho Prime de SUCESSO** (logo após `ativar_prime_anual_completo`): o erro cai no handler interno, que tenta outro INSERT em `audit_logs`, que falha de novo e sobe para o `EXCEPTION` externo do trigger. Isso **desfaz o profile Prime e a marcação do link** e cria só um profile mínimo `em_analise` (Free). Por isso o link continua "Ativo" e a conta não vira Prime.
- **no caminho Free**: se `creditar_boas_vindas_free` der qualquer erro, acontece o mesmo e não há bônus.
Correção: criar `log_evento(p_acao text, p_user uuid, p_detalhes jsonb)` que insere com as colunas reais (`action`, `entity_type='user'`, `entity_id`, + `details`/`detalhes` conforme existir) **dentro de BEGIN/EXCEPTION WHEN OTHERS THEN NULL** (log nunca derruba nada). Trocar todos os INSERT em `audit_logs` de 263/265 por `log_evento(...)`.

## Bug 3: descobrir por que `creditar_boas_vindas_free` falha (conta real: lucia, criada hoje ~17:15, saldo 10)
O profile dela tem a notificação "Bem-vindo… Sua conta foi aprovada!" (texto do `garantir_acesso_automatico`/aprovação), sinal de que o trigger caiu no fallback `em_analise` e ela foi aprovada depois sem bônus.
- Rodar como postgres: `select creditar_boas_vindas_free('<id da lucia>');` e **colar o erro exato**.
- Suspeitas: o **trigger de proteção de pontos** em `profiles` (commit 92eb5ca) barrando `UPDATE profiles SET points` dentro do trigger de cadastro (`auth.uid()` NULL); notificação com `type='info'`, que não passa no CHECK de `notifications`; `total_points_earned`.
- Corrigir a causa. Conferir também que `garantir_acesso_automatico` chama o bônus quando aprova.

## Bug 4: `ativar_prime_anual_completo`
Rodar direto num usuário de teste e colar o retorno. Se ele mesmo falhar (colunas de `subscriptions`, enum de ciclo, `fundador_numero`), corrigir.

## Depois
- Recriar `handle_new_user` com os logs seguros (sem mexer na lógica de caminhos).
- Retroativo: Free aprovados reais sem a transação de boas-vindas → creditar 1.000 (lucia incluída). Links Prime "ativos" cujo cliente já criou conta (pelo e-mail/telefone do link ou pelo `prime_token` em `raw_user_meta_data`) → ativar Prime e marcar como usado. Listar.
- Admin Links Prime: eu já ajustei as cores da página (estava texto branco em fundo claro, por isso nome, valor e o botão **Copiar** sumiam). O botão "Copiar" copia **só o link**; o WhatsApp manda a mensagem. Incluir no commit.

## Teste com evidência (colar as queries)
(a) conta nova pela VSL (e-mail sem "teste") → `point_transactions` com +1.000;
(b) link Prime novo → abrir (não pode dar "Link inválido") → criar conta → `is_fundador=true`, assinatura Prime, 2.000 + 3.000 (bloqueado), link "usado";
(c) reabrir o link → "já utilizado".
Commit `fix: logs seguros no cadastro, validar_link_prime e bônus Free` e push.
