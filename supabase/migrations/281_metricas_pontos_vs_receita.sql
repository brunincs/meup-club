-- ============================================
-- MIGRATION 281: Pontos distribuídos x receita Prime (admin)
-- Acumulado desde o início, só clientes reais (is_teste = false).
-- ============================================

CREATE OR REPLACE FUNCTION metricas_pontos_vs_receita()
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_distribuidos BIGINT;
  v_resgatados BIGINT;
  v_pendentes BIGINT;
  v_receita NUMERIC;
BEGIN
  IF NOT is_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin only');
  END IF;

  SELECT COALESCE(SUM(t.amount) FILTER (WHERE t.amount > 0), 0),
         COALESCE(ABS(SUM(t.amount) FILTER (WHERE t.amount < 0)), 0)
  INTO v_distribuidos, v_resgatados
  FROM point_transactions t
  JOIN profiles p ON p.id = t.user_id
  WHERE COALESCE(p.is_teste, false) = false;

  SELECT COALESCE(SUM(pp.pontos), 0) INTO v_pendentes
  FROM pending_points pp
  JOIN profiles p ON p.id = pp.user_id
  WHERE pp.status = 'pendente'
    AND COALESCE(p.is_teste, false) = false;

  v_receita := receita_prime_real('2024-01-01'::TIMESTAMPTZ, NOW());

  RETURN jsonb_build_object(
    'success', true,
    'pontos_distribuidos', v_distribuidos,
    'pontos_resgatados', v_resgatados,
    'pontos_em_circulacao', v_distribuidos - v_resgatados,
    'pontos_pendentes', v_pendentes,
    'receita_prime', v_receita,
    'pontos_por_real', CASE WHEN v_receita > 0 THEN ROUND(v_distribuidos / v_receita, 1) ELSE NULL END
  );
END;
$$;

GRANT EXECUTE ON FUNCTION metricas_pontos_vs_receita() TO authenticated;
