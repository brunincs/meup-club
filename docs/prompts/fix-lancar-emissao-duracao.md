# Fix: Lançar Emissão dá "invalid input syntax for type integer: 10h05min"

## Causa
A migration 255 recriou `lancar_emissao_equipe_completa` com `(v_voo->>'duracao')::INTEGER`. Só que `viagem_voos.duracao` é TEXT (migration 121, corrigido antes na 241). Toda emissão com voo que tem duração no formato "10h05min" quebra.

## O que fazer
1. Revisar `supabase/migrations/280_fix_lancar_emissao_duracao_texto.sql`, que já está pronta: é a função da 255 com `duracao` como TEXT e `escalas` com cast tolerante. Antes de aplicar, conferir se alguma migration posterior à 255 recriou essa função; se recriou, partir da versão mais recente.
2. Aplicar no Supabase do Club (dmemturmddbbzspvdgoh).
3. Procurar outras funções ativas com `'duracao')::INTEGER` e corrigir do mesmo jeito.
4. Testar: lançar uma emissão Prime com voo de duração "10h05min". Deve creditar os pontos com 1.5x.
5. Fazer commit e push na master: `fix: duracao do voo como texto em lancar_emissao_equipe_completa`.
