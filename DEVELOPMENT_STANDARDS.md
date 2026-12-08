# Padrões de desenvolvimento

Documento de referência do projeto para pessoas e para o Claude Code (carregado via `CLAUDE.md`).

## 1. Prioridades (em ordem)

1. **Segurança**
2. **Integridade dos dados**
3. Qualidade da arquitetura
4. Facilidade de manutenção
5. Experiência do usuário
6. Design visual
7. Desempenho

Quando duas prioridades conflitarem, vence a de cima. Decisões arquiteturais inseguras ou complexas demais devem ser **questionadas antes** de implementadas, com uma alternativa proposta.

## 2. Definição de pronto

Uma tarefa só está concluída quando:

1. O código segue estes padrões e `.claude/skills/owasp-secure-coding`.
2. `npm run audit` foi executado e os resultados **reais** foram analisados (nada é dado como aprovado sem execução).
3. O `SECURITY_CHECKLIST.md` foi percorrido para a área alterada.
4. Existem testes para o comportamento novo e todos passam.
5. A documentação foi atualizada quando o comportamento ou a configuração mudou.

## 3. Arquitetura

- **Camadas**: apresentação (UI) → aplicação (casos de uso/serviços) → domínio (regras de negócio puras) → infraestrutura (banco, APIs externas). Dependências apontam para dentro; o domínio não conhece framework nem banco.
- **MVC** (PHP/Laravel, Express): controller fino (valida entrada, chama serviço, formata resposta); regra de negócio em serviços; acesso a dados em repositórios/models.
- **Next.js (App Router)**: Server Components por padrão; `"use client"` só onde há interação. Acesso a dados e segredos só no servidor (Server Components, Route Handlers, Server Actions com validação e autorização). Pasta `lib/` para serviços, `components/` para UI.
- **Supabase**: RLS é a fronteira de segurança. Regras que não cabem em RLS vão para funções Postgres (`SECURITY DEFINER` revisadas) ou Edge Functions. Schema versionado em `supabase/migrations`.
- **DDD** apenas quando o domínio for rico (agendamento, pagamentos, comissões): entidades, value objects (ex.: `Dinheiro`, `CRN`), agregados com invariantes. Não aplicar DDD a CRUD simples.
- Evite abstrações especulativas (YAGNI). Três repetições antes de extrair.

## 4. Código limpo e SOLID

- Nomes descritivos em português ou inglês — **um idioma por base de código** (este projeto: identificadores curtos em inglês, textos de UI em pt-BR).
- Funções pequenas com uma responsabilidade; no máximo ~3 níveis de aninhamento; retorno antecipado.
- **S**: um motivo para mudar por módulo. **O**: estender por composição. **L**: subtipos respeitam contratos. **I**: interfaces pequenas. **D**: dependa de abstrações nas fronteiras (repositórios, clientes HTTP) para permitir testes.
- Padrões úteis: Repository, Service, Strategy (meios de pagamento), Adapter (gateways externos), Factory (criação com validação). Não use padrão sem problema concreto.
- Sem números/strings mágicos: constantes nomeadas (ex.: `COMISSAO = 0.10`).
- Comentários explicam **por quê**, não o quê.
- Sem código morto ou comentado; sem `console.log` em produção.

## 5. Linguagens e stack

| Área | Padrão |
|---|---|
| HTML5 | Semântico (`header`, `nav`, `main`, `section`, `button`), `lang="pt-BR"`, um `h1` por página |
| CSS3 | Variáveis (design tokens), mobile-first, `clamp()` para tipografia fluida, `prefers-reduced-motion`, `prefers-color-scheme` |
| JavaScript | ES2022+, `const`/`let`, módulos, `===`, `async/await` com tratamento de erro |
| TypeScript | `strict: true`, sem `any` (use `unknown` + validação), tipos gerados do Supabase (`supabase gen types`) |
| React | Componentes pequenos e puros, estado mínimo e próximo do uso, sem `dangerouslySetInnerHTML` com dado dinâmico; ver skills `react-best-practices` e `composition-patterns` |
| Next.js | App Router, Server Actions validadas com `zod`, `next/image`, `next/font`, cabeçalhos de segurança em `next.config` |
| PHP | 8.2+, `declare(strict_types=1)`, PSR-12, Composer, PDO com prepared statements, `password_hash` Argon2id |
| SQL/PostgreSQL | `snake_case`, PK `uuid`/`bigint identity`, FKs explícitas, `timestamptz`, `numeric` para dinheiro (ou centavos `integer`), constraints no banco; ver skill `supabase-postgres-best-practices` |
| APIs REST | Recursos no plural, verbos HTTP corretos, códigos de status corretos, erros no formato `{ "error": { "code", "message" } }`, paginação, versionamento |

## 6. Tratamento de erros e logs

- Erros esperados (validação, não encontrado, sem permissão) viram respostas tratadas; erros inesperados são registrados com contexto e ID de correlação e mostrados ao usuário como mensagem genérica.
- Nunca engula exceções em silêncio em fluxos críticos (pagamento, agendamento, autenticação).
- Logs estruturados (JSON) com nível, timestamp, ID de requisição, ID do usuário (não e-mail), ação e resultado. Nunca registre senha, token, dado de saúde ou de cartão.
- Monitoramento recomendado: Sentry (plano gratuito limitado) ou logs do Supabase/Vercel.

## 7. Testes

| Tipo | Ferramenta sugerida | O que cobrir |
|---|---|---|
| Unitário | Vitest / `node:test` / PHPUnit | Regras de negócio puras (preço, comissão, disponibilidade de horário) |
| Integração | Vitest + Supabase local (`supabase start`) / pgTAP | Policies de RLS (cada papel, inclusive acesso negado), funções SQL, rotas de API |
| Ponta a ponta | Playwright | Fluxos principais: cadastro, login, busca, agendamento, cancelamento |
| Qualidade | `tests/ui.test.mjs` | Responsividade, acessibilidade (axe), erros de JS |
| Segurança | `npm run audit` / `audit:full` | Segredos, SAST, dependências, DAST |

Regras: teste o comportamento, não a implementação; cada bug corrigido ganha um teste de regressão; testes de autorização sempre incluem o caso **negado**.

## 8. Git e revisão de código

- Branches curtas: `feat/...`, `fix/...`, `chore/...`; nada direto na `main` sem revisão.
- Commits pequenos, mensagem no imperativo descrevendo o porquê (Conventional Commits opcional).
- Nunca faça commit de `.env`, chaves, dumps de banco ou `node_modules`.
- Pull request: descrição, como testar, impacto de segurança, screenshots de UI. CI verde obrigatório.
- Revisão: use `/code-review`, `/security-review` e o agente `security-reviewer`.

## 9. CI/CD

- `.github/workflows/security.yml`: Gitleaks, Semgrep, npm audit, OSV-Scanner, Trivy, ESLint, html-validate, jscpd, testes E2E e OWASP ZAP baseline.
- `.github/dependabot.yml`: atualizações semanais de npm e GitHub Actions.
- Deploy só a partir de `main` com CI verde. Preview por PR quando o host permitir.

## 10. Desempenho e escalabilidade

- Metas (mobile, 4G): LCP < 2.5 s, INP < 200 ms, CLS < 0.1.
- Imagens otimizadas e dimensionadas; fontes auto-hospedadas com `font-display: swap`; JavaScript mínimo, carregado sob demanda.
- Banco: índices para filtros e policies; paginação; evite N+1; `select` só das colunas necessárias.
- Cache: assets estáticos com hash e cache longo; dados com revalidação explícita.
- Escalabilidade: serviços sem estado; filas para trabalho lento (e-mails, notificações); idempotência em operações repetíveis.

## 11. Design e UX

Seguir `.claude/skills/saas-ui-system` (tokens, componentes, dashboards, landing pages, microinterações, glassmorphism com critério, UX writing, 3D) junto com `frontend-design` e `web-design-guidelines`.

- Mobile-first, WCAG 2.1 AA, foco visível, alvos ≥ 44 px.
- Visual de produto: hierarquia clara, poucos estilos, sem gradientes e enfeites gratuitos.
- Textos em pt-BR, diretos, com verbos de ação; formatos brasileiros de moeda e data.

## 12. Ferramentas instaladas neste ambiente

| Ferramenta | Uso | Comando |
|---|---|---|
| Gitleaks | Segredos em arquivos e histórico | `gitleaks dir . --config .gitleaks.toml --redact` / `gitleaks git .` |
| Semgrep | SAST (OWASP, XSS, SQLi, regras do projeto) | `semgrep scan --metrics=off --config .semgrep/project-rules.yml .` |
| Trivy | Vulnerabilidades, segredos e misconfig | `trivy fs --scanners vuln,secret,misconfig .` |
| OSV-Scanner | Vulnerabilidades em lockfiles (banco OSV) | `osv-scanner scan source -r .` |
| npm audit | Vulnerabilidades npm | `npm audit` |
| ESLint + `no-unsanitized` + `security` | XSS e padrões perigosos em JS | `npm run lint` |
| html-validate | HTML5, acessibilidade estática, SRI | `npm run lint:html` |
| jscpd | Código duplicado | `npm run dup` |
| Playwright + axe-core | Responsividade e acessibilidade | `npm run test:e2e` |
| OWASP ZAP (Docker) | DAST baseline | `npm run audit:full` |
| Dependabot | Atualizações automáticas | GitHub (após merge na `main`) |
