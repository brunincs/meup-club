# VSL na página de vendas + liberar o resto da página após 1 min de vídeo

## Arquivos (já estão no projeto)
- `public/vsl/vsl-meup-club.mp4`: VSL vertical 720x1280, 4min10s, 18 MB, H.264 com faststart (começa a tocar antes de baixar tudo).
- `public/vsl/vsl-poster.jpg`: capa (frame com o logo Me,up Club).

## Onde
Na landing pública de `/` (a que o Home.jsx renderiza; confira se é a de `landing/` ou a de `landing-alternada/` e use a que está no ar). Opcional: a mesma VSL no `/eu-quero`, sem trava.

## Layout da dobra (antes de liberar)
- Header com logo (sem menu de navegação que pule a VSL).
- Título curto acima do vídeo: "Assista e entenda como suas viagens viram experiências" (manter o H1 atual se já for bom).
- Player vertical centralizado: no celular ocupa a largura (máx. ~420px); no desktop fica ao lado de um texto curto (2 colunas).
- `<video playsInline preload="metadata" poster=...>` com controles próprios: play grande no centro, barra de progresso, botão de som. Começar **mudo em autoplay** com selo "🔊 Toque para ouvir" e, ao tocar, voltar ao início com som. Sem `controls` nativo de pular (pode ter só play/pause).
- Abaixo do vídeo, enquanto travado: "O restante da página é liberado em 0:47…" (contagem regressiva do tempo **assistido**, não do relógio).

## Regra da trava
- Libera quando o vídeo atingir **60s de reprodução real** (somar o tempo pelo `timeupdate`, sem contar arrastar; bloquear avançar na barra antes de 60s).
- Ao liberar: animação suave revelando o resto da página, que segue a landing normal (Hero, credibilidade, como funciona, simulador, planos, FAQ…).
- **Logo abaixo do vídeo, dois botões lado a lado** (no celular um em cima do outro), aparecendo junto com a liberação:
  - **FREE**: botão com borda (secundário). Texto "Entrar grátis", com a linha pequena "70 vagas · +1.000 pts de boas-vindas". Leva para a seção de planos, card Free (`#planos` / `#free`, scroll suave e destaque no card).
  - **PRIME FUNDADOR**: botão dourado (principal). Texto "Ser Fundador", com a linha pequena "R$ 597/ano ou 6x R$ 99,50 · 30 vagas". Leva para o card Prime (`#prime`, scroll suave e destaque).
  - Valores, vagas restantes e bônus (5.000 até 30/11, depois 2.000) lidos do config/`contar_vagas()`, igual ao resto da página.
  - Mesmos dois botões repetidos no fim da página (FinalCTA), se ainda não existirem.
- Quem já liberou não fica preso de novo: guardar `meup_vsl_liberado=1` no localStorage (try/catch) e liberar direto na próxima visita.
- Não travar para: usuário logado; `?ver=1` na URL (para você e a equipe); bots/SEO (o conteúdo continua no HTML, só fica oculto visualmente com CSS, não removido).
- Se o vídeo der erro ou não carregar em 8s: liberar a página.

## Métricas (simples)
Registrar eventos (tabela de eventos que já existir, ou `console` + Vercel Analytics `track` se instalado): `vsl_play`, `vsl_30s`, `vsl_60s_liberou`, `vsl_fim`, `vsl_cta_free`, `vsl_cta_prime`.

## Qualidade
- Lighthouse mobile sem regressão grande: o vídeo não pode bloquear o carregamento (`preload="metadata"`).
- Testar no iPhone (Safari e navegador do Instagram/WhatsApp): autoplay mudo + playsInline.
`npm run build`, commit `feat: VSL na landing com liberação após 1 min` e push.
