#!/usr/bin/env bash
# Auditoria técnica automática do projeto.
#   bash scripts/audit.sh          -> verificações estáticas + testes
#   bash scripts/audit.sh --full   -> + OWASP ZAP baseline (requer Docker)
# Cada etapa registra PASS / FAIL / WARN / SKIP. Sai com código 1 se houver FAIL.
# Nada aqui é simulado: se uma ferramenta não estiver instalada, a etapa é SKIP.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
export PATH="$HOME/.local/bin:$PATH"
FULL=0; [[ "${1:-}" == "--full" ]] && FULL=1
OUT="$ROOT/reports"; mkdir -p "$OUT"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
SUMMARY="$OUT/audit-$STAMP.md"
RULES_DIR="${SEMGREP_RULES_DIR:-$HOME/.cache/semgrep-rules}"
declare -a ROWS=()
FAILS=0

have() { command -v "$1" >/dev/null 2>&1; }
record() { # status, etapa, detalhe
  ROWS+=("| $2 | $1 | $3 |")
  [[ "$1" == FAIL ]] && FAILS=$((FAILS + 1))
  printf '  -> %-4s %s — %s\n' "$1" "$2" "$3"
}
step() { echo; echo "== $1"; }

# 1. Segredos ------------------------------------------------------------------
step "1. Segredos (Gitleaks: arquivos + histórico Git)"
if have gitleaks; then
  gitleaks dir . --config .gitleaks.toml --no-banner --redact --report-format json --report-path "$OUT/gitleaks-dir.json" >/dev/null 2>&1; d=$?
  gitleaks git . --config .gitleaks.toml --no-banner --redact --report-format json --report-path "$OUT/gitleaks-git.json" >/dev/null 2>&1; g=$?
  n=$(python3 -c "import json;print(len(json.load(open('$OUT/gitleaks-dir.json')))+len(json.load(open('$OUT/gitleaks-git.json'))))" 2>/dev/null || echo "?")
  if [[ $d -eq 0 && $g -eq 0 ]]; then record PASS "Segredos (Gitleaks)" "0 vazamentos"; else record FAIL "Segredos (Gitleaks)" "$n achado(s) — ver reports/gitleaks-*.json"; fi
else record SKIP "Segredos (Gitleaks)" "gitleaks não instalado"; fi

# 2. SAST ----------------------------------------------------------------------
step "2. SAST (Semgrep: regras do projeto + OWASP/JS/HTML/segredos)"
if have semgrep; then
  CFG=(--config .semgrep/project-rules.yml)
  if curl -s -o /dev/null --max-time 5 https://semgrep.dev; then
    CFG+=(--config p/owasp-top-ten --config p/javascript --config p/typescript --config p/secrets --config p/php --config p/sql-injection --config p/xss)
    src="registry"
  elif [[ -d "$RULES_DIR" ]]; then
    for d in javascript typescript html php generic/secrets; do [[ -d "$RULES_DIR/$d" ]] && CFG+=(--config "$RULES_DIR/$d"); done
    src="semgrep-rules local"
  else src="só regras do projeto"; fi
  semgrep scan --metrics=off --disable-version-check --quiet --exclude node_modules --exclude reports --exclude .claude \
    "${CFG[@]}" --json --output "$OUT/semgrep.json" . >/dev/null 2>&1
  read -r err warn tot < <(python3 - "$OUT/semgrep.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1])); r=d.get("results",[])
print(sum(x["extra"]["severity"]=="ERROR" for x in r), sum(x["extra"]["severity"]=="WARNING" for x in r), len(r))
for x in r: print(f'     {x["extra"]["severity"]:7} {x["check_id"].split(".")[-1]} {x["path"]}:{x["start"]["line"]}', file=sys.stderr)
PY
  )
  if [[ "${err:-1}" -gt 0 ]]; then record FAIL "SAST (Semgrep, $src)" "$err erro(s), $warn alerta(s)";
  elif [[ "${warn:-0}" -gt 0 ]]; then record WARN "SAST (Semgrep, $src)" "$warn alerta(s) para revisar";
  else record PASS "SAST (Semgrep, $src)" "0 achados"; fi
else record SKIP "SAST (Semgrep)" "semgrep não instalado"; fi

# 3. Lint de segurança e qualidade ----------------------------------------------
step "3. ESLint (XSS via innerHTML, eval, qualidade)"
if [[ -x node_modules/.bin/eslint ]]; then
  npx eslint . -f json -o "$OUT/eslint.json" >/dev/null 2>&1
  read -r e w < <(python3 -c "import json;d=json.load(open('$OUT/eslint.json'));print(sum(f['errorCount'] for f in d),sum(f['warningCount'] for f in d))")
  python3 -c "
import json,collections;d=json.load(open('$OUT/eslint.json'));c=collections.Counter(m['ruleId'] for f in d for m in f['messages'])
[print(f'     {n:4} {k}') for k,n in c.most_common()]"
  if [[ $e -gt 0 ]]; then record FAIL "ESLint (segurança/qualidade)" "$e erro(s), $w alerta(s)"; elif [[ $w -gt 0 ]]; then record WARN "ESLint (segurança/qualidade)" "$w alerta(s)"; else record PASS "ESLint (segurança/qualidade)" "0 problemas"; fi
else record SKIP "ESLint" "rode npm ci"; fi

# 4. HTML / acessibilidade estática --------------------------------------------
step "4. html-validate (HTML5 + regras a11y + SRI)"
if [[ -x node_modules/.bin/html-validate ]]; then
  npx html-validate -f json index.html > "$OUT/html-validate.json" 2>/dev/null; rc=$?
  n=$(python3 -c "import json;d=json.load(open('$OUT/html-validate.json'));print(sum(f['errorCount'] for f in d))" 2>/dev/null || echo 0)
  python3 -c "
import json,collections;d=json.load(open('$OUT/html-validate.json'));c=collections.Counter(m['ruleId'] for f in d for m in f['messages'])
[print(f'     {n:4} {k}') for k,n in c.most_common()]" 2>/dev/null
  [[ $rc -eq 0 ]] && record PASS "HTML/a11y estático" "0 erros" || record FAIL "HTML/a11y estático" "$n erro(s)"
else record SKIP "html-validate" "rode npm ci"; fi

# 5. Dependências ---------------------------------------------------------------
step "5. Dependências (npm audit, OSV-Scanner, Trivy, desatualizadas)"
if [[ -f package-lock.json ]]; then
  npm audit --json > "$OUT/npm-audit.json" 2>/dev/null
  read -r hi tot < <(python3 -c "import json;v=json.load(open('$OUT/npm-audit.json'))['metadata']['vulnerabilities'];print(v['high']+v['critical'],v['total'])")
  [[ $hi -gt 0 ]] && record FAIL "npm audit" "$tot vulnerabilidade(s), $hi alta/crítica" || record PASS "npm audit" "$tot vulnerabilidade(s) (0 alta/crítica)"
  npm outdated --json > "$OUT/npm-outdated.json" 2>/dev/null
  o=$(python3 -c "import json;print(len(json.load(open('$OUT/npm-outdated.json'))))" 2>/dev/null || echo 0)
  [[ $o -gt 0 ]] && record WARN "Dependências desatualizadas" "$o pacote(s) — ver reports/npm-outdated.json" || record PASS "Dependências desatualizadas" "todas atualizadas"
fi
# Bibliotecas carregadas por CDN dentro do HTML também são dependências.
cdn=$(grep -oE 'cdn\.jsdelivr\.net/npm/[^"'"'"' ]+|unpkg\.com/[^"'"'"' ]+' index.html 2>/dev/null | sort -u)
[[ -n "$cdn" ]] && echo "     Dependências via CDN (verifique versão e SRI): $cdn"
if have osv-scanner; then
  osv-scanner scan source -r . --format json > "$OUT/osv.json" 2>/dev/null; rc=$?
  n=$(python3 -c "import json;d=json.load(open('$OUT/osv.json'));print(sum(len(p.get('vulnerabilities',[])) for r in d.get('results',[]) for p in r.get('packages',[])))" 2>/dev/null || echo "?")
  if [[ $rc -eq 0 || $rc -eq 128 ]]; then record PASS "OSV-Scanner" "0 vulnerabilidades conhecidas"; elif [[ $rc -eq 1 ]]; then record FAIL "OSV-Scanner" "$n vulnerabilidade(s)"; else record WARN "OSV-Scanner" "não concluiu (código $rc; banco OSV inacessível?)"; fi
else record SKIP "OSV-Scanner" "não instalado"; fi
if have trivy; then
  trivy fs --quiet --scanners vuln,secret,misconfig --severity HIGH,CRITICAL --skip-dirs node_modules --skip-dirs .claude --skip-dirs reports \
    --exit-code 1 --format table --output "$OUT/trivy.txt" . >/dev/null 2>&1; rc=$?
  if [[ $rc -eq 0 ]]; then record PASS "Trivy (vuln/secret/misconfig)" "0 HIGH/CRITICAL"; elif [[ $rc -eq 1 ]]; then record FAIL "Trivy (vuln/secret/misconfig)" "achados HIGH/CRITICAL — ver reports/trivy.txt"; else record WARN "Trivy" "não concluiu (código $rc; banco de vulnerabilidades inacessível?)"; fi
else record SKIP "Trivy" "não instalado"; fi

# 6. Código duplicado -----------------------------------------------------------
step "6. Código duplicado (jscpd)"
if [[ -x node_modules/.bin/jscpd ]]; then
  npx jscpd --config .jscpd.json --reporters json --output "$OUT/jscpd" . >/dev/null 2>&1; rc=$?
  pct=$(python3 -c "import json;print(round(json.load(open('$OUT/jscpd/jscpd-report.json'))['statistics']['total']['percentage'],2))" 2>/dev/null || echo "?")
  [[ $rc -eq 0 ]] && record PASS "Duplicação (jscpd)" "${pct}% (limite 5%)" || record FAIL "Duplicação (jscpd)" "${pct}% acima do limite de 5%"
else record SKIP "jscpd" "rode npm ci"; fi

# 7. Testes automatizados (E2E: a11y, responsividade, erros JS) ------------------
step "7. Testes automatizados (node:test + Playwright + axe-core)"
if node -e "require('playwright')" 2>/dev/null || [[ -d node_modules/playwright ]]; then
  node --test tests/*.test.mjs > "$OUT/tests.txt" 2>&1; rc=$?
  grep -E '^# (pass|fail)|^not ok|Violações|^\s+\[' "$OUT/tests.txt" | sed 's/^/     /' | head -40
  p=$(grep -oE '^# pass [0-9]+' "$OUT/tests.txt" | grep -oE '[0-9]+'); f=$(grep -oE '^# fail [0-9]+' "$OUT/tests.txt" | grep -oE '[0-9]+')
  [[ $rc -eq 0 ]] && record PASS "Testes E2E (a11y/responsivo)" "${p:-0} passaram" || record FAIL "Testes E2E (a11y/responsivo)" "${f:-?} falharam, ${p:-0} passaram — ver reports/tests.txt"
else record SKIP "Testes E2E" "playwright indisponível"; fi

# 8. DAST (OWASP ZAP baseline) --------------------------------------------------
step "8. DAST (OWASP ZAP baseline)"
if [[ $FULL -eq 1 ]]; then
  if have docker && docker info >/dev/null 2>&1; then
    IMG="${ZAP_IMAGE:-zaproxy/zap-stable}"
    PORT=4173 HOST=0.0.0.0 node scripts/serve.mjs > "$OUT/serve.log" 2>&1 & SRV=$!
    sleep 1
    docker run --rm --network host -v "$ROOT:/zap/wrk:rw" -u "$(id -u):$(id -g)" "$IMG" \
      zap-baseline.py -t http://127.0.0.1:4173/ -c .zap-rules.tsv -r reports/zap.html -J reports/zap.json -I > "$OUT/zap.txt" 2>&1; rc=$?
    kill $SRV 2>/dev/null
    s=$(grep -E '^FAIL-NEW|^WARN-NEW|^PASS' "$OUT/zap.txt" | tail -1)
    if grep -qE 'FAIL-NEW: [1-9]' "$OUT/zap.txt"; then record FAIL "DAST (ZAP baseline)" "$s"; elif [[ $rc -le 2 ]] && grep -q 'PASS:' "$OUT/zap.txt"; then
      grep -qE 'WARN-NEW: [1-9]' "$OUT/zap.txt" && record WARN "DAST (ZAP baseline)" "$s" || record PASS "DAST (ZAP baseline)" "$s"
    else record WARN "DAST (ZAP baseline)" "não concluiu (código $rc) — ver reports/zap.txt"; fi
  else record SKIP "DAST (ZAP baseline)" "Docker indisponível"; fi
else record SKIP "DAST (ZAP baseline)" "use --full"; fi

# Resumo ------------------------------------------------------------------------
{
  echo "# Auditoria técnica — $STAMP"
  echo
  echo "Commit: \`$(git rev-parse --short HEAD 2>/dev/null)\`"
  echo
  echo "| Verificação | Status | Detalhe |"
  echo "|---|---|---|"
  printf '%s\n' "${ROWS[@]}"
  echo
  echo "Itens que exigem revisão humana/IA (não automatizáveis): ver SECURITY_CHECKLIST.md seções B–E."
} > "$SUMMARY"
echo; cat "$SUMMARY"; echo; echo "Relatórios em: reports/"
[[ $FAILS -gt 0 ]] && { echo "RESULTADO: REPROVADO ($FAILS falha(s))"; exit 1; }
echo "RESULTADO: APROVADO nas verificações automáticas (revise os WARN e o checklist manual)"
