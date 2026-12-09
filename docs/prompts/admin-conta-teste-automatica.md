# Contas admin não contam como cliente (Aline e futuras)

## Contexto
A conta da Aline (lineesteves@gmail.com) é admin, mas aparece em Assinaturas Prime e nas Métricas (Prime 4, receita R$ 2.388). Conta de admin/equipe nunca deve contar como cliente. As métricas já excluem `profiles.is_teste = true`.

## O que fazer

1. **Migration `278_admin_conta_teste.sql`**
   - `UPDATE profiles SET is_teste = true, is_fundador = false, fundador_numero = NULL WHERE role IN ('admin','super_admin');`
   - Criar a função e o trigger `BEFORE INSERT OR UPDATE OF role ON profiles`: se `NEW.role IN ('admin','super_admin')`, setar `NEW.is_teste = true`, `NEW.is_fundador = false` e `NEW.fundador_numero = NULL`.
   - NÃO cancelar a assinatura Prime dos admins: eles precisam continuar vendo o app como Prime para testar.
   - Aplicar no Supabase do Club (dmemturmddbbzspvdgoh).

2. **`src/services/adminService.js` → `fetchAllSubscriptions`**: já está alterado para buscar `profiles(name, email, is_teste)` e filtrar `is_teste`. Só conferir e incluir no commit.

3. **Conferir outras telas do admin** que contam assinantes ou fundadores sem filtrar `is_teste` (ex.: AdminFundadores, AdminDashboard, contadores de vagas Free/Fundador). Aplicar o mesmo filtro onde faltar.

4. **Validar com SQL:**
   - `select email, role, is_teste from profiles where role in ('admin','super_admin');` → todos com `is_teste = true`.
   - Contar as assinaturas `active` de quem não é teste: devem ser 3.

5. Rodar o build, fazer commit e push na **master**: `fix: contas admin marcadas como teste e fora das métricas/assinaturas`. Confirmar que saiu um deploy novo no Vercel.

## Resultado esperado
Métricas: Prime 3, receita R$ 1.791. Assinaturas Prime: 3 assinantes, sem a Aline. Fundadores: só clientes reais.
