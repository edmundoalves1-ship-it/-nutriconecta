---
name: pre-delivery-audit
description: Portão de qualidade obrigatório antes de declarar qualquer funcionalidade, correção ou projeto como concluído. Roda a auditoria automática real (scripts/audit.sh), faz a revisão manual guiada pelo SECURITY_CHECKLIST.md e emite parecer APROVADO/REPROVADO com evidências. Use quando o usuário pedir "finalizar", "entregar", "está pronto?", "auditar", "revisar antes do deploy", ou quando você estiver prestes a dizer que algo está pronto.
---

# Auditoria pré-entrega

Um sistema **não está pronto** só porque funciona visualmente. Este fluxo é obrigatório antes de concluir.

## Regras inegociáveis
- **Nunca invente resultado.** Todo status vem da saída real de um comando executado nesta sessão. Se uma ferramenta não rodou, o status é `NÃO EXECUTADO` com o motivo.
- Achado de segurança só é descartado com justificativa técnica registrada (use a skill `fp-check` para casos duvidosos).
- Exceções (ex.: chave pública) ficam registradas em `.gitleaksignore`/comentário `nosemgrep` com o motivo.

## Passo 1 — Verificações automáticas
```bash
npm ci                 # se node_modules não existir
npm run audit          # estático + testes
npm run audit:full     # + OWASP ZAP baseline (precisa de Docker)
```
Leia `reports/audit-*.md` e os relatórios detalhados em `reports/`.

## Passo 2 — Revisão de código focada no diff
- Rode `git diff` contra a base. Use a skill `differential-review` para mudanças de segurança relevantes.
- Delegue ao agente `security-reviewer` (revisão independente com o `SECURITY_CHECKLIST.md`).
- Para tudo que é novo em Supabase/SQL: skills `supabase` e `supabase-postgres-best-practices`; se houver acesso ao projeto, rode os *advisors* de segurança e desempenho (`get_advisors`).
- Para UI: skill `web-design-guidelines` sobre os arquivos alterados.

## Passo 3 — Checklist manual
Percorra `SECURITY_CHECKLIST.md` (seções A–F) marcando cada item como OK / FALHA / N/A, com evidência (`arquivo:linha`, comando ou teste).

## Passo 4 — Parecer
Responda neste formato:

```
## Parecer técnico: APROVADO | APROVADO COM RESSALVAS | REPROVADO
Commit: <hash>

| # | Área | Status | Evidência |
|---|------|--------|-----------|
| 1 | Vulnerabilidades de segurança (SAST/DAST) | ... | ... |
| 2 | Autenticação e autorização | ... | ... |
| 3 | Exposição de dados sensíveis / segredos | ... | ... |
| 4 | Banco de dados (RLS, constraints, migrações) | ... | ... |
| 5 | Código duplicado / organização | ... | ... |
| 6 | Responsividade | ... | ... |
| 7 | Acessibilidade (WCAG 2.1 AA) | ... | ... |
| 8 | Desempenho | ... | ... |
| 9 | Dependências | ... | ... |
| 10 | Testes automatizados | ... | ... |

Bloqueadores: ...
Ressalvas aceitas (com justificativa): ...
Não executado (e por quê): ...
```

Critério: qualquer FALHA em 1–4 ou 10 => **REPROVADO**. FALHA em 5–9 => no máximo **APROVADO COM RESSALVAS**, com plano de correção.
