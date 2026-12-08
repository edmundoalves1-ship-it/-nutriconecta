---
name: saas-ui-system
description: Padrões de UI/UX do projeto para interfaces com acabamento de produto SaaS profissional — design tokens, tipografia e hierarquia, layout mobile-first, componentes, dashboards administrativos, landing pages, microinterações, glassmorphism com critério, UX writing em pt-BR, acessibilidade WCAG 2.1 AA e cenas 3D com Three.js / React Three Fiber. Use ao criar ou alterar telas, componentes, estilos ou animações. Complementa as skills frontend-design (direção estética) e web-design-guidelines (revisão).
---

# Sistema de UI do projeto

Objetivo: parecer **produto**, não template. Cada elemento precisa de motivo para existir.

## Antes de desenhar
1. Leia os tokens existentes (variáveis CSS em `:root`) e reutilize-os. Não crie cor/espaçamento "solto".
2. Defina a tarefa principal da tela e a ação primária (uma por tela/seção).
3. Projete primeiro em **375 px**, depois amplie (768, 1024, 1440).

## Design tokens (fonte única da verdade)
- Cores: neutros (fundo, superfície, borda, texto 1/2/3) + 1 cor de marca + 1 de acento + semânticas (sucesso, alerta, erro, info). Contraste mínimo 4.5:1 para texto, 3:1 para elementos de UI e texto ≥ 24 px.
- Espaçamento em escala de 4 px (4, 8, 12, 16, 24, 32, 48, 64).
- Raio: 2–3 valores no máximo. Sombras: 2–3 níveis, suaves.
- Tipografia: escala modular (ex.: 12/14/16/20/24/32/40); máx. 2 famílias; `font-variant-numeric: tabular-nums` em números de tabelas/preços; linhas de 45–75 caracteres.
- Suporte a tema escuro via tokens, não via sobrescrita pontual.

## Evitar (aparência de template)
- Gradientes em tudo, *blobs* decorativos, sombras pesadas, ícones genéricos enfeitando cada título.
- Cartões dentro de cartões; 4 tamanhos de botão; textos centralizados longos.
- Hero com "Bem-vindo à plataforma do futuro". Use texto concreto sobre o benefício.
- Animações sem propósito ou longas (> 300 ms em interações).

## Componentes
- Estados obrigatórios: padrão, hover, foco visível (`:focus-visible`, anel ≥ 2 px), ativo, desabilitado, carregando, vazio, erro, sucesso.
- Formulários: rótulo visível (não só placeholder), ajuda e erro ligados por `aria-describedby`, validação ao sair do campo, mensagem que diz como corrigir, botão de envio com estado de carregamento e proteção contra duplo clique.
- Alvos de toque ≥ 44×44 px. Modais: foco preso, `Esc` fecha, foco volta ao gatilho.
- Tabelas de dashboard: cabeçalho fixo, alinhamento numérico à direita, ordenação acessível, paginação, estado vazio útil; em mobile vire lista de cartões.

## Dashboards administrativos
- Topo: 3–5 KPIs com variação e período explícito. Depois tendências, depois tabelas acionáveis.
- Filtros persistem na URL. Ações destrutivas pedem confirmação e oferecem desfazer quando possível.
- Gráficos: use a skill `dataviz`.

## Landing pages
- Estrutura: proposta de valor clara (o quê, para quem, resultado) → prova (números, depoimentos reais) → como funciona (3 passos) → preço transparente → FAQ → CTA.
- LCP < 2.5 s: imagem principal otimizada (`AVIF/WebP`, `width/height`, `fetchpriority="high"`), fontes com `font-display: swap` e preferencialmente auto-hospedadas.

## Microinterações e movimento
- 120–200 ms para hover/press, 200–300 ms para entrada de painéis; `ease-out` na entrada, `ease-in` na saída.
- Anime só `transform` e `opacity`.
- Respeite `@media (prefers-reduced-motion: reduce)` — desligue movimentos não essenciais.

## Glassmorphism (com critério)
- Apenas em superfícies sobrepostas a conteúdo visual rico (barra fixa, modal sobre imagem). Nunca em texto longo.
- `backdrop-filter: blur(12px) saturate(140%)`, fundo com alfa ≥ 0.6 para manter contraste, borda de 1 px semitransparente, e *fallback* sólido com `@supports not (backdrop-filter: blur(1px))`.

## UX writing (pt-BR)
- Verbos de ação nos botões ("Agendar consulta", não "Enviar"). Frases curtas, voz ativa, segunda pessoa ("você").
- Erros: o que aconteceu + como resolver, sem culpar o usuário e sem detalhes técnicos.
- Estados vazios ensinam o próximo passo.
- Formatos brasileiros: `R$ 1.234,56`, `dd/mm/aaaa`, `Intl.NumberFormat('pt-BR')`.

## 3D com Three.js / React Three Fiber
- Use 3D só quando agrega (visualizar produto, dado espacial, momento de marca). Nunca bloqueie o conteúdo principal.
- R3F: `@react-three/fiber` + `@react-three/drei`; carregue a cena com `dynamic(() => import(...), { ssr: false })` / `React.lazy` e `Suspense` com *placeholder* estático.
- Desempenho: `dpr={[1, 2]}`, `frameloop="demand"` quando a cena é estática, geometria instanciada, texturas comprimidas (KTX2/Basis), modelos com Draco/Meshopt, `dispose` ao desmontar, alvo de 60 fps em notebook médio e 30 fps em celular.
- Acessibilidade: o `<canvas>` recebe `aria-hidden` ou descrição textual equivalente; respeite `prefers-reduced-motion` (pausar animação); toda informação também existe fora do 3D.
- Segurança: não carregue modelos/texturas de URLs fornecidas por usuários; use origem própria com CSP.

## Verificação
- `npm run test:e2e` (responsividade 375/768/1440 + axe WCAG AA) e skill `web-design-guidelines` sobre os arquivos alterados.
- Screenshots ficam em `reports/screenshot-*.png` — olhe-os antes de entregar.
