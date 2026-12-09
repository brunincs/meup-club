-- ============================================
-- MIGRATION 278: Contas admin nunca contam como cliente
-- - Marca admin/super_admin existentes como is_teste, sem fundador
-- - Trigger garante o mesmo para admins futuros (INSERT ou mudança de role)
-- - NÃO mexe em subscriptions: admin continua Prime para testar o app
-- ============================================

UPDATE profiles
SET is_teste = true, is_fundador = false, fundador_numero = NULL
WHERE role IN ('admin', 'super_admin');

CREATE OR REPLACE FUNCTION marcar_admin_como_teste()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.role IN ('admin', 'super_admin') THEN
    NEW.is_teste := true;
    NEW.is_fundador := false;
    NEW.fundador_numero := NULL;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_admin_conta_teste ON profiles;
CREATE TRIGGER trg_admin_conta_teste
  BEFORE INSERT OR UPDATE OF role ON profiles
  FOR EACH ROW
  EXECUTE FUNCTION marcar_admin_como_teste();
