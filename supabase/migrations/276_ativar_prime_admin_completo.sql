-- ============================================
-- MIGRATION 276: ativar_prime pelo admin credita bônus completo
-- Ao ativar Prime pelo painel admin, a pessoa recebe:
-- - Subscription Prime ativa
-- - Fundador (se houver vaga)
-- - 2.000 pts imediatos
-- - 3.000 pts bloqueados (até 30/11)
-- - Notificação de boas-vindas
-- ============================================

CREATE OR REPLACE FUNCTION public.ativar_prime(
  p_user_id UUID,
  p_ciclo subscription_ciclo,
  p_origem TEXT DEFAULT 'manual',
  p_origem_ref TEXT DEFAULT NULL,
  p_provider TEXT DEFAULT NULL,
  p_provider_subscription_id TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_admin_id UUID;
  v_user_name TEXT;
  v_user_status TEXT;
  v_result JSONB;
BEGIN
  -- Verificar permissão (webhook pode chamar sem auth)
  IF p_origem != 'webhook' THEN
    SELECT id INTO v_admin_id
    FROM profiles
    WHERE id = auth.uid()
      AND role IN ('admin', 'super_admin');

    IF v_admin_id IS NULL THEN
      RETURN jsonb_build_object(
        'success', false,
        'error', 'Acesso negado: apenas admins podem ativar Prime'
      );
    END IF;
  END IF;

  -- Verificar se usuário existe
  SELECT name, status_acesso INTO v_user_name, v_user_status
  FROM profiles
  WHERE id = p_user_id;

  IF v_user_name IS NULL THEN
    RETURN jsonb_build_object(
      'success', false,
      'error', 'Usuário não encontrado'
    );
  END IF;

  -- Para ciclo ANUAL, usar ativar_prime_anual_completo que credita tudo
  IF p_ciclo = 'anual' THEN
    SELECT ativar_prime_anual_completo(
      p_user_id,
      COALESCE(p_origem, 'admin'),
      p_origem_ref
    ) INTO v_result;

    -- Adicionar info extra no retorno
    IF (v_result->>'success')::BOOLEAN THEN
      v_result := v_result || jsonb_build_object(
        'ciclo', 'anual',
        'origem', COALESCE(p_origem, 'admin'),
        'bonus_creditado', true
      );
    END IF;

    RETURN v_result;
  END IF;

  -- Para ciclo MENSAL (não existe mais, mas manter compatibilidade)
  -- Usar lógica antiga sem bônus
  RETURN jsonb_build_object(
    'success', false,
    'error', 'Apenas plano anual está disponível'
  );
END;
$$;

-- ============================================
-- GARANTIR PERMISSÕES
-- ============================================

GRANT EXECUTE ON FUNCTION public.ativar_prime(UUID, subscription_ciclo, TEXT, TEXT, TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.ativar_prime(UUID, subscription_ciclo, TEXT, TEXT, TEXT, TEXT) TO service_role;

NOTIFY pgrst, 'reload schema';

DO $$
BEGIN
  RAISE NOTICE '✓ Migration 276: ativar_prime pelo admin agora credita bônus completo';
  RAISE NOTICE '  - Usa ativar_prime_anual_completo internamente';
  RAISE NOTICE '  - Fundador + 2.000 pts + 3.000 pts bloqueados';
END $$;
