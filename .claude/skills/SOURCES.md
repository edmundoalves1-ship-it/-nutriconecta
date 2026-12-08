# Procedência das skills instaladas

Instaladas em 2026-12-08 a partir de repositórios oficiais, após leitura do conteúdo
(SKILL.md, referências e scripts). Arquivos de teste e metadados de outros agentes
(`agents/openai.yaml`, `test_*.py`) foram removidos. Nenhum hook de terceiros foi instalado.

| Skill | Origem | Commit | Licença |
|---|---|---|---|
| sharp-edges | github.com/trailofbits/skills `plugins/sharp-edges` | 149d7b2 | CC BY-SA 4.0 |
| differential-review | github.com/trailofbits/skills `plugins/differential-review` | 149d7b2 | CC BY-SA 4.0 |
| semgrep | github.com/trailofbits/skills `plugins/static-analysis/skills/semgrep` | 149d7b2 | CC BY-SA 4.0 |
| supply-chain-risk-auditor | github.com/trailofbits/skills `plugins/supply-chain-risk-auditor` | 149d7b2 | CC BY-SA 4.0 |
| fp-check | github.com/trailofbits/skills `plugins/fp-check` (sem o hook Stop do plugin) | 149d7b2 | CC BY-SA 4.0 |
| variant-analysis | github.com/trailofbits/skills `plugins/variant-analysis` | 149d7b2 | CC BY-SA 4.0 |
| supabase | github.com/supabase/agent-skills | c9be0e9 | MIT |
| supabase-postgres-best-practices | github.com/supabase/agent-skills | c9be0e9 | MIT |
| web-design-guidelines | github.com/vercel-labs/agent-skills | 5a37a63 | MIT |
| composition-patterns | github.com/vercel-labs/agent-skills | 5a37a63 | MIT |
| frontend-design | github.com/anthropics/skills | c82f95b | ver LICENSE.txt da skill |
| webapp-testing | github.com/anthropics/skills | c82f95b | ver LICENSE.txt da skill |
| owasp-secure-coding | criada para este projeto (OWASP Top 10, ASVS 5.0, Cheat Sheets) | — | — |
| pre-delivery-audit | criada para este projeto | — | — |
| saas-ui-system | criada para este projeto | — | — |

Para atualizar: clonar o repositório de origem, comparar com `diff -r`, revisar e copiar.
