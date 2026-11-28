-- ============================================
-- MIGRATION 275: Add admin lineesteves@gmail.com
-- ============================================

DO $$
BEGIN
  -- Bypass trigger de proteção
  PERFORM set_config('app.internal_credit', 'true', true);

  UPDATE profiles
  SET role = 'admin'
  WHERE email = 'lineesteves@gmail.com';

  PERFORM set_config('app.internal_credit', 'false', true);

  RAISE NOTICE '✓ lineesteves@gmail.com agora é admin';
END $$;
