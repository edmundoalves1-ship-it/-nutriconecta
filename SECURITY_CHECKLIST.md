# Checklist de aprovação técnica e segurança

Use antes de considerar **qualquer** funcionalidade ou projeto concluído.
Marque cada item como `OK`, `FALHA` ou `N/A`, sempre com evidência (comando executado, teste, `arquivo:linha`).
Baseado em OWASP Top 10, OWASP ASVS 5.0 (nível 2) e OWASP API Security Top 10.

> Um sistema **não está pronto** porque funciona visualmente. Está pronto quando passa por este checklist.

## Como executar

```bash
npm ci
npm run audit         # automático: segredos, SAST, lint, HTML, dependências, duplicação, testes E2E
npm run audit:full    # + DAST (OWASP ZAP baseline, precisa de Docker)
```

No Claude Code: peça "rode a auditoria pré-entrega" (skill `pre-delivery-audit`) ou "use o agente security-reviewer".

---

## A. Verificações automáticas (`npm run audit`)

| # | Verificação | Ferramenta | Critério de aprovação |
|---|---|---|---|
| A1 | Segredos no código e no histórico Git | Gitleaks | 0 achados (exceções só em `.gitleaksignore` com justificativa) |
| A2 | Vulnerabilidades no código (SAST) | Semgrep (OWASP Top 10 + regras do projeto) | 0 ERROR; WARNING revisados |
| A3 | XSS via `innerHTML`, `eval`, padrões perigosos | ESLint (`no-unsanitized`, `security`) | 0 erros ou cada ocorrência revisada e justificada |
| A4 | HTML válido, SRI, landmarks | html-validate | 0 erros |
| A5 | Dependências vulneráveis | npm audit, OSV-Scanner, Trivy | 0 HIGH/CRITICAL |
| A6 | Dependências desatualizadas | npm outdated, Dependabot | Revisado; sem versão sem suporte |
| A7 | Código duplicado | jscpd | ≤ 5% |
| A8 | Responsividade (375 / 768 / 1440 px) | Playwright | Sem rolagem horizontal, sem erro de JS |
| A9 | Acessibilidade WCAG 2.1 AA | axe-core | 0 violações sérias/críticas |
| A10 | Cabeçalhos e configuração HTTP (DAST) | OWASP ZAP baseline | 0 FAIL; WARN revisados |

## B. Autenticação e autorização (manual)

- [ ] B1. Toda rota/ação/consulta não pública exige usuário autenticado **no servidor/RLS**.
- [ ] B2. Autorização por objeto: usuário não lê nem altera recurso de outro (teste IDOR com 2 contas).
- [ ] B3. RBAC: papéis vêm de tabela/`app_metadata`, nunca de `user_metadata` ou do cliente.
- [ ] B4. Ações administrativas checam papel admin no banco (policy/função), não só na UI.
- [ ] B5. Mensagens de login/recuperação não revelam se o e-mail existe.
- [ ] B6. Senhas: mínimo 8 (ideal 12+), proteção contra senhas vazadas ativada, hash Argon2id/bcrypt (ou provedor gerenciado).
- [ ] B7. Rate limiting/CAPTCHA em login, cadastro, reset de senha e OTP.
- [ ] B8. Sessão: logout invalida no servidor; tokens com expiração; cookies `HttpOnly; Secure; SameSite`.
- [ ] B9. MFA disponível para administradores.
- [ ] B10. URLs de redirecionamento (login, e-mail) restritas por allowlist (Supabase: *Redirect URLs*).

## C. Exposição de dados sensíveis (manual)

- [ ] C1. Nenhum segredo (`service_role`, `sb_secret_`, chaves de API privadas) no front-end, Git ou logs.
- [ ] C2. Variáveis públicas (`NEXT_PUBLIC_*`, `VITE_*`) contêm só valores públicos.
- [ ] C3. Respostas de API e `select` retornam só os campos necessários (sem `select *` para dados de outros usuários).
- [ ] C4. Erros mostram mensagem genérica; detalhes técnicos só no log do servidor.
- [ ] C5. Logs não registram senha, token, dados de saúde ou de pagamento.
- [ ] C6. Dados de saúde (LGPD, dado sensível) acessíveis só ao paciente e ao profissional da consulta.
- [ ] C7. CSP configurada; scripts de terceiros com versão fixa e SRI.
- [ ] C8. Sem source maps, modo debug ou listagem de diretórios em produção.

## D. Banco de dados (manual + advisors do Supabase)

- [ ] D1. RLS habilitada em **todas** as tabelas do schema `public`.
- [ ] D2. Nenhuma policy `USING (true)` / `WITH CHECK (true)` em dado privado.
- [ ] D3. Colunas sensíveis (preço, status de verificação, comissão, papel) não podem ser alteradas pelo cliente.
- [ ] D4. Constraints garantem integridade: `NOT NULL`, `CHECK`, `UNIQUE`, FKs com `ON DELETE` definido.
- [ ] D5. Funções `SECURITY DEFINER` com `SET search_path = ''` e `EXECUTE` revogado de `public`/`anon` quando não necessário.
- [ ] D6. Consultas parametrizadas (sem SQL concatenado).
- [ ] D7. Índices para colunas usadas em filtros, joins e policies de RLS.
- [ ] D8. Mudanças de schema versionadas em migrações (`supabase/migrations`), testadas localmente antes de produção.
- [ ] D9. Backups/PITR configurados para produção.
- [ ] D10. Supabase *Security Advisor* e *Performance Advisor* sem alertas ERROR.

## E. Entrada, saída e integrações (manual)

- [ ] E1. Toda entrada validada no servidor por allowlist (tipo, tamanho, formato).
- [ ] E2. Dados dinâmicos inseridos no HTML com escape/`textContent`/JSX; URLs validadas (`https:` apenas).
- [ ] E3. Mutação nunca via `GET`; proteção CSRF quando a sessão é por cookie.
- [ ] E4. Requisições de saída com URL controlada pelo usuário: allowlist e bloqueio de IPs internos (SSRF).
- [ ] E5. Uploads: allowlist de tipo (magic bytes), tamanho máximo, nome aleatório, bucket privado, URL assinada.
- [ ] E6. Webhooks verificam assinatura HMAC e são idempotentes.
- [ ] E7. CORS restrito a origens conhecidas.
- [ ] E8. Links `target="_blank"` com `rel="noopener noreferrer"`.

## F. Qualidade, UX e operação (manual)

- [ ] F1. Testes automatizados cobrem o fluxo principal e regras de negócio críticas; todos passam.
- [ ] F2. Estados de carregamento, vazio, erro e sucesso implementados.
- [ ] F3. Navegação completa por teclado; foco visível; modais prendem e devolvem o foco.
- [ ] F4. Contraste ≥ 4.5:1 (texto) e alvos de toque ≥ 44 px.
- [ ] F5. Desempenho: LCP < 2.5 s, CLS < 0.1, INP < 200 ms (Lighthouse/Web Vitals em mobile).
- [ ] F6. Erros de produção são capturados (logs/monitoramento) com ID de correlação.
- [ ] F7. Documentação (README) atualizada: como rodar, variáveis de ambiente, decisões de segurança.
- [ ] F8. Commits pequenos e descritivos; CI verde.

---

## Critério final

- Qualquer `FALHA` em **A1–A5, B, C, D1–D6, F1** ⇒ **REPROVADO**.
- `FALHA` apenas em itens de qualidade/UX/desempenho ⇒ **APROVADO COM RESSALVAS**, com plano de correção registrado.
- Itens não executados devem ser declarados como **NÃO EXECUTADO** — nunca como OK.
