#!/usr/bin/env bash
# PostToolUse (Edit|Write|MultiEdit): roda Gitleaks no arquivo recém-editado.
# Se encontrar segredo, devolve exit 2 -> o Claude recebe o aviso e deve corrigir.
# Sem gitleaks instalado, não bloqueia (apenas avisa no stderr).
set -uo pipefail
input="$(cat)"
file="$(printf '%s' "$input" | python3 -c 'import sys,json; d=json.load(sys.stdin); print(d.get("tool_input",{}).get("file_path",""))' 2>/dev/null)"
[[ -z "$file" || ! -f "$file" ]] && exit 0
case "$file" in */node_modules/*|*/reports/*|*/.claude/skills/*) exit 0;; esac
command -v gitleaks >/dev/null 2>&1 || { echo "aviso: gitleaks não instalado; varredura de segredos ignorada" >&2; exit 0; }
root="${CLAUDE_PROJECT_DIR:-$(git -C "$(dirname "$file")" rev-parse --show-toplevel 2>/dev/null || pwd)}"
cfg=(); [[ -f "$root/.gitleaks.toml" ]] && cfg=(--config "$root/.gitleaks.toml")
ign=(); [[ -f "$root/.gitleaksignore" ]] && ign=(--gitleaks-ignore-path "$root/.gitleaksignore")
out="$(cd "$root" && gitleaks dir "$(realpath --relative-to="$root" "$file")" "${cfg[@]}" "${ign[@]}" --no-banner --redact -v 2>&1)"
if [[ $? -eq 1 ]]; then
  echo "BLOQUEIO DE SEGURANÇA: possível segredo em $file (Gitleaks). Remova-o, use variável de ambiente e, se ele já foi publicado, oriente a rotação. Detalhes:" >&2
  printf '%s\n' "$out" | sed 's/\x1b\[[0-9;]*m//g' | grep -E 'RuleID|Line|File' >&2
  exit 2
fi
exit 0
