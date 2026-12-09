# Notificação antiga de Fundador + dados do cadastro no perfil

## 1. Notificação "Parabéns, Fundador! … número da sorte … R$ 497/ano" não pode mais aparecer
A função ativa (migration 268, a que `ativar_prime`/`ativar_prime_anual_completo` usa) ainda tem a lógica antiga de sorteio:
- `gerar_numero_sorte()`, `INSERT INTO fundadores (... numero_sorte ...)`, `preco_renovacao = 497.00`, a notificação acima e `'numero_sorte'`/`'preco_renovacao', 497` no retorno.
Corrigir (migration nova):
- **Preço de renovação do Fundador: 597** (R$ 597/ano garantido). Corrigir também as assinaturas já criadas com 497.
- Sem número da sorte: não gerar nem gravar (se a coluna for NOT NULL, deixar NULL/default; não apagar a coluna).
- **Sem número de Fundador visível para o cliente:** não mostrar "vaga #N" em nenhuma notificação, tela ou selo do cliente. (Internamente pode continuar contando as vagas para o limite de 30, mas só o admin vê.)
- **Manter o selo "Fundador"** (selo-fundador.svg) no perfil/dashboard do cliente Fundador, só sem número.
- Notificação nova, simples: título **"Bem-vindo ao Prime! 👑"**, mensagem **"Seus 2.000 pts de boas-vindas já estão disponíveis."** (+ " Os 3.000 pts de lançamento liberam em dd/mm." quando houver). Nada de número, vaga, sorteio ou preço.
- Procurar e limpar qualquer outra função ativa com "número da sorte"/"sorteio"/"497": `select proname from pg_proc where prosrc ilike any (array['%sorte%','%sorteio%','%497%']);`.
- Apagar as notificações antigas "Parabéns, Fundador!" que já foram enviadas com número da sorte.

## 2. Dados do cadastro (WhatsApp, e-mail, CPF) já preenchidos no perfil
Hoje o `Cadastro.jsx` coleta CPF e WhatsApp, mas o `AuthContext.signUp` nem recebe esses campos (assinatura: `{ email, password, name, referrerId, acceptedTerms, codigoEntrada, origemCadastro, primeToken }`), então eles se perdem.
- `signUp`: receber `cpf` e `whatsapp` (só dígitos) e mandar nos metadados (`cpf`, `phone`).
- `handle_new_user`: gravar `phone` (WhatsApp) e `email` no profile. **CPF:** usar o esquema de criptografia que já existe (migration 042: `cpf_encrypted` via `encrypt_cpf()`), do mesmo jeito que o resto do sistema grava CPF; não deixar CPF em texto puro se o padrão é criptografado.
- Retirar o CPF de `raw_user_meta_data` depois de gravar (UPDATE em `auth.users` removendo a chave `cpf`), para não ficar exposto nos metadados.
- Página Perfil: WhatsApp e e-mail aparecem preenchidos. CPF aparece mascarado (***.***.***-12), como hoje no admin.
- "Completar perfil" (missão) continua pedindo só o que falta (cidade, estado, nascimento).
- Retroativo: para contas criadas que tenham `phone`/`cpf` nos metadados e vazios no profile, preencher.

## Teste
Conta nova pela VSL com WhatsApp e CPF → Perfil já mostra os dois. Link Prime novo → notificação "Bem-vindo ao Prime! 👑" sem número/vaga/sorte e renovação 597.
Commit `fix: fundador sem sorteio (597) e dados do cadastro no perfil` e push.
