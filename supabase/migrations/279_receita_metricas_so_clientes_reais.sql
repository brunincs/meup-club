-- ============================================
-- MIGRATION 279: Receita das métricas só de clientes reais
-- Antes: soma de prime_links usados (incluía links da conta admin/teste)
--        e a estimativa de R$597 só entrava se a soma fosse zero.
-- Agora: links usados por quem NÃO é teste
--        + R$597 por assinatura Prime ativa (não teste) sem link usado.
-- ============================================

CREATE OR REPLACE FUNCTION receita_prime_real(p_inicio TIMESTAMPTZ, p_fim TIMESTAMPTZ)
RETURNS NUMERIC
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    COALESCE((
      SELECT SUM(l.valor_pago)
      FROM prime_links l
      JOIN profiles p ON p.id = l.usado_por
      WHERE l.status = 'usado'
        AND l.usado_em BETWEEN p_inicio AND p_fim
        AND COALESCE(p.is_teste, false) = false
    ), 0)
    +
    COALESCE((
      SELECT COUNT(*) * 597
      FROM subscriptions s
      JOIN profiles p ON p.id = s.user_id
      WHERE s.plano = 'prime'
        AND s.status = 'active'
        AND s.created_at BETWEEN p_inicio AND p_fim
        AND COALESCE(p.is_teste, false) = false
        AND NOT EXISTS (
          SELECT 1 FROM prime_links l
          WHERE l.usado_por = s.user_id AND l.status = 'usado'
        )
    ), 0);
$$;

REVOKE ALL ON FUNCTION receita_prime_real(TIMESTAMPTZ, TIMESTAMPTZ) FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.metricas_prime_fundador(p_inicio timestamp with time zone DEFAULT NULL::timestamp with time zone, p_fim timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_fundadores INTEGER;
  v_vagas_restantes INTEGER;
  v_receita NUMERIC;
  v_links_gerados INTEGER;
  v_links_usados INTEGER;
  v_links_ativos INTEGER;
  v_links_expirados INTEGER;
  v_conversoes_free_prime INTEGER;
BEGIN
  IF NOT is_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin only');
  END IF;

  -- Período padrão: desde o início
  IF p_inicio IS NULL THEN
    p_inicio := '2024-01-01'::TIMESTAMPTZ;
  END IF;
  IF p_fim IS NULL THEN
    p_fim := NOW();
  END IF;

  -- Fundadores (30 vagas)
  SELECT COUNT(*) INTO v_fundadores
  FROM profiles
  WHERE is_fundador = true
    AND fundador_numero IS NOT NULL
    AND COALESCE(is_teste, false) = false;

  v_vagas_restantes := 30 - v_fundadores;

  -- Receita: links usados por clientes reais + R$597 por Prime ativo sem link usado
  v_receita := receita_prime_real(p_inicio, p_fim);

  -- Links Prime stats
  SELECT COUNT(*) INTO v_links_gerados
  FROM prime_links
  WHERE criado_em BETWEEN p_inicio AND p_fim;

  SELECT COUNT(*) INTO v_links_usados
  FROM prime_links
  WHERE status = 'usado'
    AND usado_em BETWEEN p_inicio AND p_fim;

  SELECT COUNT(*) INTO v_links_ativos
  FROM prime_links
  WHERE status = 'ativo'
    AND expira_em > NOW();

  SELECT COUNT(*) INTO v_links_expirados
  FROM prime_links
  WHERE status IN ('expirado', 'cancelado')
    OR (status = 'ativo' AND expira_em <= NOW());

  -- Conversão Free → Prime no período
  SELECT COUNT(*) INTO v_conversoes_free_prime
  FROM subscriptions s
  JOIN profiles p ON p.id = s.user_id
  WHERE s.plano = 'prime'
    AND s.status = 'active'
    AND s.created_at BETWEEN p_inicio AND p_fim
    AND COALESCE(p.is_teste, false) = false;

  RETURN jsonb_build_object(
    'success', true,
    'fundadores', v_fundadores,
    'vagas_restantes', GREATEST(0, v_vagas_restantes),
    'receita', v_receita,
    'links_gerados', v_links_gerados,
    'links_usados', v_links_usados,
    'links_ativos_sem_uso', v_links_ativos,
    'links_expirados', v_links_expirados,
    'conversoes_free_prime', v_conversoes_free_prime
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.metricas_receita_periodo(p_inicio timestamp with time zone DEFAULT NULL::timestamp with time zone, p_fim timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_receita_links NUMERIC;
  v_primes_periodo INTEGER;
BEGIN
  IF NOT is_admin() THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin only');
  END IF;

  IF p_inicio IS NULL THEN p_inicio := '2024-01-01'::TIMESTAMPTZ; END IF;
  IF p_fim IS NULL THEN p_fim := NOW(); END IF;

  -- Receita: links usados por clientes reais + R$597 por Prime ativo sem link usado
  v_receita_links := receita_prime_real(p_inicio, p_fim);

  SELECT COUNT(*) INTO v_primes_periodo
  FROM subscriptions s
  JOIN profiles p ON p.id = s.user_id
  WHERE s.plano = 'prime'
    AND s.status = 'active'
    AND s.created_at BETWEEN p_inicio AND p_fim
    AND COALESCE(p.is_teste, false) = false;

  RETURN jsonb_build_object(
    'success', true,
    'receita', v_receita_links,
    'primes_periodo', v_primes_periodo
  );
END;
$function$;
