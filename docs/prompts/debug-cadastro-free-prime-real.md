# AINDA QUEBRADO (depois do b6fa586): Free sem 1.000, link Prime não vira Prime, link pode ser reusado

O Bruno testou de novo depois do deploy: cadastro Free entrou sem os 1.000; cadastro pelo link Prime ficou Free e sem os 2.000. **Desta vez quero prova com dados reais do banco, não só o build passando.**

## 1. Provar o que está ATIVO no banco (colar os resultados na resposta)
- A migration 263 foi aplicada no projeto remoto? (`supabase migration list` ou `select * from supabase_migrations.schema_migrations order by version desc limit 5;`)
- `select tgname, tgenabled, tgfoid::regproc from pg_trigger where tgrelid='auth.users'::regclass and not tgisinternal;` → existe mais de um trigger de novo usuário? Algum antigo rodando DEPOIS e sobrescrevendo?
- `select prosrc ilike '%prime_token%' as tem_prime, prosrc ilike '%creditar_boas_vindas_free%' as tem_free from pg_proc where proname='handle_new_user';`
- Corpo atual de `creditar_boas_vindas_free` e de `ativar_prime`.
- As 3 últimas contas criadas: `profiles` (status_acesso, origem_acesso, is_fundador, is_teste, points), `auth.users.raw_user_meta_data` (veio `prime_token`? veio `origem_cadastro`?), `point_transactions` e `subscriptions` delas.
- `audit_logs`/log de erros do trigger, se existir.
- **ATENÇÃO `is_teste`:** se as contas novas estão nascendo com `is_teste = true` (default, ou e-mail com "teste"), o `creditar_boas_vindas_free` pula. Conferir o default da coluna e a regra que marca teste.

## 2. Corrigir a causa real
Possíveis causas a eliminar uma a uma:
- trigger antigo concorrente;
- `is_teste` marcando contas reais;
- `SECURITY DEFINER`/`search_path` faltando (função não acha `plano_config`/`point_transactions`);
- `EXCEPTION WHEN OTHERS` engolindo o erro;
- o profile sendo criado também pelo front (AuthContext fallback) ANTES do trigger, e o `INSERT` do trigger caindo em conflito/ignorado;
- `prime_token` não chegando nos metadados (conferir o payload real do signUp no front).

## 3. Link Prime de uso único (regra do Bruno)
- Quem já se cadastrou ou ativou por um link: o link fica `usado` para sempre.
- Ao abrir um link usado: mostrar "Este link já foi utilizado. Se você é o titular, faça login." Sem botão de criar conta, e o token não pode ser aproveitado no signUp.
- No `handle_new_user` e no `resgatar_link_prime`: só aceitar token com status `ativo`, não expirado e `usado_por IS NULL`. Fazer isso com `UPDATE ... WHERE status='ativo' AND usado_por IS NULL RETURNING`, que é atômico e impede dois cadastros simultâneos com o mesmo link.
- Se o link for usado com uma conta que já é Prime: marcar usado, sem bônus de novo.

## 4. Botão "Ser Fundador" da VSL
Já troquei no `VSLGate.jsx` o `window.open` (bloqueado em navegador do Instagram/WhatsApp e por bloqueador de pop-up) por um link `<a href=wa.me…>`. Incluir no commit e testar no celular.

## 5. Teste com evidência
Em aba anônima, criar 2 contas NOVAS (e-mails sem a palavra "teste"):
(a) `/cadastro?origem=vsl` → mostrar a query de `point_transactions` com +1.000.
(b) link Prime novo → criar conta → mostrar `profiles.is_fundador=true`, `subscriptions` Prime ativa e transações 2.000 (disponível) + 3.000 (bloqueado); reabrir o link → "já utilizado"; tentar cadastrar outra conta com o mesmo token → fica Free.
Colar os resultados das queries na resposta. Depois excluir as contas de teste.
Commit `fix: bônus Free e link Prime funcionando (com prova)` e push.
