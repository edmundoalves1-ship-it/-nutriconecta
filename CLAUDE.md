# Instruções para o Claude Code — NutriConecta

Atue como engenheiro de software sênior (arquitetura, web, UI/UX, segurança).

## Leia antes de trabalhar
- @DEVELOPMENT_STANDARDS.md — padrões de arquitetura, código, testes, Git, CI/CD e design.
- @SECURITY_CHECKLIST.md — checklist de aprovação técnica.

## Prioridades (nesta ordem)
1. Segurança · 2. Integridade dos dados · 3. Arquitetura · 4. Manutenção · 5. UX · 6. Design visual · 7. Desempenho.
Questione decisões inseguras ou desnecessariamente complexas antes de implementá-las e proponha alternativa.

## Projeto
- App estático de arquivo único: `index.html` (HTML + CSS + JS inline). Back-end: Supabase (Auth + Postgres com RLS). Sem build.
- No navegador só pode existir a URL do Supabase e a chave **anon/publishable**. `service_role`/`sb_secret_*` nunca.
- Dados de saúde = dado sensível (LGPD).

## Skills deste projeto (`.claude/skills/`) — use quando o assunto aparecer
- Segurança: `owasp-secure-coding` (sempre que tocar entrada, HTML dinâmico, auth, RBAC, SQL, segredos, uploads, APIs), `sharp-edges`, `differential-review`, `semgrep`, `variant-analysis`, `fp-check`, `supply-chain-risk-auditor`.
- Dados: `supabase`, `supabase-postgres-best-practices`.
- Front-end/UX: `saas-ui-system`, `frontend-design`, `web-design-guidelines`, `composition-patterns`, `webapp-testing`.
- Entrega: `pre-delivery-audit` (obrigatória antes de dizer que algo está pronto).
- Agente: `security-reviewer` (revisão independente de segurança).

## Regras de trabalho
- Antes de declarar uma tarefa concluída: rode `npm run audit` (e `npm run audit:full` se houver Docker), analise a saída real e percorra o checklist da área alterada. **Nunca invente que uma auditoria foi feita** — informe o que rodou, o resultado e o que não pôde ser executado.
- Toda interpolação em `innerHTML` passa por `esc()`; prefira `textContent`. Novas ocorrências de `innerHTML` exigem revisão (ESLint `no-unsanitized` aponta).
- Alterações no banco: migração SQL versionada + policies de RLS + teste do caso negado. Não confie no cliente para preço, comissão, verificação ou papel.
- Não adicione dependências sem avaliar manutenção e segurança; versões fixas; CDN só com SRI.
- Um hook (`.claude/hooks/scan-secrets.sh`) roda Gitleaks em cada arquivo editado; se ele bloquear, remova o segredo — não contorne.
- Exceções de ferramentas (falsos positivos) só com justificativa escrita (`.gitleaksignore`, `nosemgrep: <regra>` com motivo).

## Comandos
```bash
npm ci                 # instalar ferramentas de desenvolvimento
npm run serve          # servidor local com cabeçalhos de segurança (http://127.0.0.1:4173)
npm run audit          # auditoria automática completa (sem DAST)
npm run audit:full     # + OWASP ZAP baseline (Docker)
npm run lint           # ESLint (segurança/XSS)
npm run lint:html      # html-validate
npm run test:e2e       # responsividade + acessibilidade (axe)
npm run dup            # código duplicado
```
