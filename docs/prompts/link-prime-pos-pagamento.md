# Botões da VSL + link Prime pós-pagamento (via WhatsApp)

## Fluxo de venda
- Botão **FREE** (abaixo da VSL e no FinalCTA): vai direto para o cadastro, `/cadastro?origem=vsl`. Entra aprovado na hora, com os 1.000 pts de boas-vindas (regra já existente). Registrar `origem_acesso`/`origem_cadastro = 'vsl'` para as métricas (ajustar o CHECK se precisar).
- Botão **PRIME FUNDADOR**: abre o WhatsApp `https://wa.me/5516988126568?text=` com a mensagem "Olá! Vim pela página do Me,up Club e quero ser Prime Fundador." (URL-encoded). O pagamento é combinado no WhatsApp.
- Depois que a pessoa paga, o admin gera um **link Prime individual** e manda para ela. Ao abrir o link, ela cria a conta (ou faz login, se já tiver) e **entra direto como Prime Fundador**, com o bônus de boas-vindas.

## Link Prime: tem que ser individual e de uso único
Um link fixo vazaria e qualquer um viraria Prime de graça. Então:
1. Migration: tabela `prime_links` (id, token TEXT UNIQUE com 24+ caracteres aleatórios, nome_cliente, telefone, email opcional, valor_pago, forma_pagamento, criado_por, criado_em, expira_em (padrão +7 dias), usado_por UUID, usado_em, status ativo/usado/cancelado/expirado). RLS: só admin lê/escreve. O cliente usa via RPC.
2. RPC `admin_gerar_link_prime(nome, telefone, email, valor, forma)` → retorna o token. Bloquear se as vagas de Fundador acabaram (`contar_vagas()`).
3. RPC `resgatar_link_prime(p_token)` (SECURITY DEFINER, usa `auth.uid()`): valida (ativo, não expirado, não usado) → chama a função oficial `ativar_prime` (anual, origem `link_pagamento`, ref = id do link). Ela já: aprova o acesso, marca como Fundador e ocupa a vaga, credita o bônus Prime pela REGRA NOVA abaixo e notifica. Depois marca o link como usado. Idempotente.
4. Página `/prime/ativar?t=TOKEN`:
   - Mostra "Bem-vindo(a), Prime Fundador! 👑", o nome do cliente e o que ele ganha (lendo o bônus atual).
   - Não logado → botões "Criar minha conta" / "Já tenho conta", que levam ao cadastro/login guardando o token (localStorage) e voltam para concluir automaticamente.
   - Logado → botão "Ativar meu Prime" → RPC → confete → dashboard.
   - Erros claros: link inválido, já usado, expirado, vagas esgotadas (com botão do WhatsApp).
   - O cadastro feito por esse fluxo NÃO deve receber os 1.000 do Free em vez do bônus Prime (garantir que não paga os dois; Prime prevalece).
5. Admin: nova aba "Links Prime" (em Fundadores ou Assinaturas):
   - Formulário: nome, WhatsApp, e-mail (opcional), valor pago, forma (Pix/cartão/parcelado).
   - "Gerar link" → mostra o link, botão **Copiar** e botão **Enviar no WhatsApp** (`wa.me/<telefone>?text=` com mensagem pronta: "Pagamento confirmado! 🎉 Aqui está seu acesso Prime Fundador ao Me,up Club: <link>. Crie sua conta por ele e seus pontos de boas-vindas já entram.").
   - Lista com status (ativo/usado por quem/expirado), botão cancelar e gerar novo.
6. Métricas: links gerados x usados; vendas Prime por origem (vsl/whatsapp).

## Regra nova do bônus Prime (vale para TODA ativação Prime, não só o link)
- **2.000 pts de boas-vindas: disponíveis na hora** (sem carência).
- **3.000 pts extras de lançamento** (só para quem ativar até 30/11/2026 23:59): ficam **bloqueados por 7 dias** e liberam automaticamente depois disso.
- Ajustar a função oficial `ativar_prime` (e o que a migration 221 criou para o bônus de lançamento) para seguir isso: duas transações, a de 2.000 sem carência e a de 3.000 com a carência de 7 dias que já existe.
- Notificação: "Bem-vindo ao Prime! 👑 +2.000 pts já disponíveis. +3.000 pts de lançamento liberam em dd/mm."
- Textos do site/upsell: "+2.000 pts na hora + 3.000 extras até 30/11 (liberados em 7 dias)". Depois de 30/11 só "+2.000 pts de boas-vindas".
- Prime já ativado com tudo bloqueado: liberar agora os 2.000 de boas-vindas (manter os 3.000 na carência original). Me listar.

## Teste
Gerar link → abrir em aba anônima → criar conta → vira Prime Fundador, vaga 1/30 → 2/30, 2.000 disponíveis na hora + 3.000 bloqueados por 7 dias, sem os 1.000 do Free → abrir o mesmo link de novo = "já utilizado". Depois cancelar o teste e excluir a conta.
`npm run build`, commit `feat: link Prime individual pós-pagamento + botões da VSL` e push. Me diga a migration.
