-- ============================================
-- MIGRATION 277: Registrar Ju como Fundadora
-- + Permitir numero_sorte NULL (não usamos mais)
-- ============================================

-- Permitir numero_sorte NULL (removemos o sorteio)
ALTER TABLE fundadores ALTER COLUMN numero_sorte DROP NOT NULL;

DO $$
DECLARE
  v_user_id UUID;
  v_sub_id UUID;
  v_vaga INTEGER;
  v_dias INTEGER;
  v_liberar_em TIMESTAMPTZ;
  v_saldo INTEGER;
BEGIN
  -- Buscar a Ju
  SELECT p.id, s.id INTO v_user_id, v_sub_id
  FROM profiles p
  JOIN subscriptions s ON s.user_id = p.id AND s.status = 'active' AND s.plano = 'prime'
  WHERE p.email = 'juspuri@yahoo.com.br';

  IF v_user_id IS NULL THEN
    RAISE NOTICE 'Usuário juspuri@yahoo.com.br não encontrado ou não é Prime';
    RETURN;
  END IF;

  -- Verificar se já é fundadora
  IF EXISTS (SELECT 1 FROM fundadores WHERE user_id = v_user_id) THEN
    RAISE NOTICE 'Ju já é fundadora';
    RETURN;
  END IF;

  -- Registrar como Fundadora
  SELECT COALESCE(MAX(vaga_numero), 0) + 1 INTO v_vaga FROM fundadores;

  INSERT INTO fundadores (user_id, subscription_id, vaga_numero, numero_sorte)
  VALUES (v_user_id, v_sub_id, v_vaga, NULL);

  UPDATE profiles SET is_fundador = true, fundador_numero = v_vaga WHERE id = v_user_id;

  RAISE NOTICE '✓ Ju registrada como Fundadora #%', v_vaga;

  -- Verificar se já tem bônus de boas-vindas
  IF NOT EXISTS (SELECT 1 FROM point_transactions WHERE user_id = v_user_id AND reason ILIKE '%boas-vindas%') THEN
    -- Creditar 2.000 pts imediatos
    PERFORM set_config('app.internal_credit', 'true', true);

    SELECT COALESCE(points, 0) INTO v_saldo FROM profiles WHERE id = v_user_id;

    UPDATE profiles SET
      points = v_saldo + 2000,
      total_points_earned = COALESCE(total_points_earned, 0) + 2000
    WHERE id = v_user_id;

    INSERT INTO point_transactions (user_id, amount, type, reason, balance_before, balance_after)
    VALUES (v_user_id, 2000, 'credit', 'Bônus de boas-vindas Prime', v_saldo, v_saldo + 2000);

    PERFORM set_config('app.internal_credit', 'false', true);
    RAISE NOTICE '✓ Creditado 2.000 pts de boas-vindas';
  ELSE
    RAISE NOTICE '- Bônus de boas-vindas já existe';
  END IF;

  -- Verificar se já tem bônus de lançamento
  IF NOT EXISTS (SELECT 1 FROM pending_points WHERE user_id = v_user_id AND motivo ILIKE '%lançamento%') THEN
    v_dias := 7;
    v_liberar_em := NOW() + (v_dias || ' days')::INTERVAL;

    INSERT INTO pending_points (user_id, pontos, motivo, liberar_em, subscription_id, status)
    VALUES (v_user_id, 3000, 'Bônus de lançamento Prime (libera em 7 dias)', v_liberar_em, v_sub_id, 'pendente');

    RAISE NOTICE '✓ Creditado 3.000 pts bloqueados (libera em %)', v_liberar_em;
  ELSE
    RAISE NOTICE '- Bônus de lançamento já existe';
  END IF;

  -- Notificação
  INSERT INTO notifications (user_id, type, title, message, icon)
  VALUES (v_user_id, 'subscription', 'Bem-vindo ao Prime! 👑',
    'Seus 2.000 pts de boas-vindas já estão disponíveis. Os 3.000 pts de lançamento liberam em 7 dias.',
    'crown')
  ON CONFLICT DO NOTHING;

  RAISE NOTICE '════════════════════════════════════════';
  RAISE NOTICE '✓ Ju (juspuri@yahoo.com.br) corrigida!';
  RAISE NOTICE '  - Fundadora #%', v_vaga;
  RAISE NOTICE '  - 2.000 pts boas-vindas';
  RAISE NOTICE '  - 3.000 pts bloqueados';
  RAISE NOTICE '════════════════════════════════════════';
END $$;
