# URGENTE (já estamos enviando o link): Free sem 1.000 pts e link Prime não vira Prime

## Regra (como deve funcionar, sem nenhuma ação manual)
- **Link Free** (`/cadastro?origem=vsl` ou qualquer cadastro comum): conta criada → aprovada → **+1.000 pts disponíveis na hora**.
- **Link Prime individual** (`/prime/ativar?t=TOKEN`): a pessoa só cria a conta (ou faz login) e **já sai Prime Fundador**, com **2.000 pts na hora + 3.000 bloqueados 7 dias (até 30/11)**. Sem botão extra de "Ativar" depois do cadastro e sem o admin ativar nada. NÃO recebe os 1.000 do Free.

## Problemas encontrados
1. **Prime:** `PrimeAtivar.jsx` salva o token em `localStorage('meup_prime_token')` e manda para `/cadastro?origem=link_prime`, mas o `Cadastro.jsx` não lê esse token. Depois do cadastro a pessoa vai para o dashboard e nada é ativado.
2. **Free:** contas novas não estão recebendo os 1.000. Diagnosticar com uma conta recente: `point_transactions` dela, `select prosrc from pg_proc where proname in ('handle_new_user','creditar_boas_vindas_free','garantir_acesso_automatico')`, e ver se o trigger em `auth.users` aponta para a versão certa (a 232 ou posterior) e se `creditar_boas_vindas_free` está retornando cedo (checagem de `is_teste`, "já creditado", status ainda não aprovado na hora da chamada, erro engolido por EXCEPTION). Me explique a causa.

## Correção (fazer no servidor, à prova de navegador)
1. `AuthContext.signUp`: enviar nos metadados `prime_token` (do localStorage ou do `?t=`) junto com `origem_cadastro`.
2. `handle_new_user` (uma versão só, final):
   - Se veio `prime_token` válido → cria o profile e chama a lógica de `resgatar_link_prime` para o NEW.id (via `ativar_prime`): Prime Fundador, vaga, 2.000 na hora + 3.000 em carência. Marca o link como usado. **Não** credita o Free.
   - Senão → aprova se houver vaga Free e chama `creditar_boas_vindas_free(NEW.id)` **depois** de o profile existir com `status_acesso='aprovado'`. Garantir que ela não sai cedo por engano.
   - Erros no bônus nunca derrubam o cadastro, mas são registrados (tabela de log/`audit_logs`), não engolidos em silêncio.
3. `PrimeAtivar.jsx`:
   - Deslogado → botões "Criar minha conta" / "Já tenho conta".
   - No **login** de conta existente, ao voltar com o token → ativa automaticamente (sem pedir outro clique) e mostra confete.
   - Logado → ativa automaticamente ao abrir (ou um clique só, se preferir manter a confirmação).
4. `Cadastro.jsx`: se veio de `origem=link_prime`, mostrar no topo "Você está criando sua conta **Prime Fundador** 👑". Depois do cadastro, ir para o dashboard com toast "Bem-vindo ao Prime! +2.000 pts".
5. Rede de segurança: no dashboard, se existir `meup_prime_token` no localStorage e a conta ainda for Free → chamar `resgatar_link_prime` e limpar o token.
6. Corrigir quem já entrou errado hoje:
   - Free aprovados (não teste) sem a transação de boas-vindas → creditar 1.000.
   - Contas criadas por link Prime (link ativo cujo cliente já se cadastrou, achado pelo e-mail/telefone do link ou pelo `origem_cadastro='link_prime'`) → ativar Prime com o token certo.
   Me listar quem foi ajustado.

## Teste obrigatório (aba anônima, contas novas)
(a) `/cadastro?origem=vsl` → dashboard com **1.000 pts**.
(b) Gerar link Prime → abrir → Criar minha conta → dashboard **Prime Fundador**, 2.000 disponíveis + 3.000 bloqueados, vaga +1, sem os 1.000 do Free; reabrir o link = "já utilizado".
(c) Link Prime com conta já existente (Free) → login → vira Prime automaticamente.
Excluir as contas de teste no fim.
`npm run build`, commit `fix: cadastro Free com 1.000 e link Prime ativa automático no cadastro` e push. Me diga a migration.
