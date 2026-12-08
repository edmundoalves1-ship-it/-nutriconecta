---
name: owasp-secure-coding
description: Regras de codificação segura baseadas em OWASP Top 10 (2021/2025) e OWASP ASVS 5.0 para aplicações web (HTML/JS/TS, React/Next.js, Node, PHP, PostgreSQL/Supabase). Use SEMPRE que escrever ou revisar código que toque em entrada do usuário, HTML dinâmico, autenticação, autorização/RBAC, sessões e cookies, senhas, criptografia, segredos e variáveis de ambiente, consultas SQL, chamadas HTTP de saída (SSRF), upload de arquivos, rate limiting, APIs REST, mensagens de erro e logs.
---

# Codificação segura (OWASP Top 10 + ASVS)

Prioridade do projeto: **segurança > integridade dos dados > arquitetura > manutenção > UX > visual > desempenho**.
Se um pedido exigir quebrar uma regra abaixo, pare, explique o risco e proponha a alternativa segura.

## Como usar
1. Antes de codar, identifique as **fronteiras de confiança** da funcionalidade: o que vem do usuário, do banco, de terceiros.
2. Aplique as regras das seções relevantes.
3. Ao terminar, rode `npm run audit` e percorra `SECURITY_CHECKLIST.md`. Use o agente `security-reviewer` para revisão independente.
4. Nunca declare "seguro" sem evidência (saída de ferramenta, teste ou leitura de código citada com `arquivo:linha`).

## 1. Validação e sanitização de entrada (ASVS V2 / A03)
- Valide **no servidor** (ou no banco, via constraints/RLS). Validação no cliente é só UX.
- Use *allowlist* (tipo, formato, tamanho, faixa, enum). Rejeite o que não casa; não tente "limpar".
- Schemas: `zod`/`valibot` (TS), `filter_var` + validação explícita (PHP), `CHECK`/`NOT NULL`/`ENUM`/FK (Postgres).
- Normalize antes de validar (trim, Unicode NFC, lower-case de e-mail).
- Limite tamanho de corpo da requisição, de arrays e de strings.

## 2. XSS (A03 / ASVS V3)
- Padrão: renderize texto com `textContent`, JSX (`{valor}`), ou templates com escape automático.
- `innerHTML`, `outerHTML`, `insertAdjacentHTML`, `document.write`, `dangerouslySetInnerHTML`, `v-html`: **proibidos com dados dinâmicos** sem escape. Se inevitável, toda interpolação passa por função de escape testada (`&<>"'`), ou por **DOMPurify** quando o conteúdo precisa ser HTML.
- Escapar não protege contextos de URL/JS: valide esquemas de URL (`https:`/`mailto:` apenas; bloqueie `javascript:`/`data:`), nunca interpole em `on*=` ou `<script>`.
- **CSP** obrigatória em produção: `default-src 'self'; script-src 'self' <cdns fixos>; object-src 'none'; base-uri 'none'; frame-ancestors 'none'`. Evite `'unsafe-inline'`; use nonce/hash.
- Scripts de CDN: versão fixa + `integrity` (SRI) + `crossorigin="anonymous"`, ou empacote localmente.

## 3. SQL Injection (A03 / ASVS V1.2)
- Só consultas parametrizadas: query builder do Supabase, `$1` no `pg`, `prepare`/`bindValue` no PDO, ORM.
- Nunca concatene/interpole entrada em SQL, incluindo `ORDER BY`/nomes de coluna (use allowlist).
- Funções `SECURITY DEFINER` no Postgres: `SET search_path = ''`, nomes totalmente qualificados, validar argumentos, `REVOKE EXECUTE ... FROM public` e conceder só aos papéis necessários.
- PHP: `PDO::ATTR_EMULATE_PREPARES => false`, `PDO::ERRMODE_EXCEPTION`.

## 4. CSRF (A01 / ASVS V3.5)
- APIs com token Bearer no header (ex.: Supabase JS) não são vulneráveis a CSRF clássico.
- Se usar cookie de sessão: `SameSite=Lax` ou `Strict` **e** token anti-CSRF (synchronizer ou double-submit) em toda mutação; verifique `Origin`/`Sec-Fetch-Site`.
- Nunca faça mutação em `GET`.
- Next.js Server Actions já checam Origin; Route Handlers não — implemente.

## 5. SSRF (A10 / ASVS V1.3)
- Não busque URLs fornecidas pelo usuário. Se necessário: allowlist de hosts, só `https`, resolva DNS e bloqueie IPs privados/loopback/link-local/metadata (`169.254.169.254`, `fd00::/8`, `127.0.0.0/8`, `10/8`, `172.16/12`, `192.168/16`), desative redirects ou revalide cada salto, timeout curto, limite de tamanho da resposta.
- Webhooks: valide assinatura HMAC com comparação em tempo constante.

## 6. Autenticação (A07 / ASVS V6)
- Use provedor maduro (Supabase Auth, Auth.js, Clerk). Não invente fluxo de login.
- Senhas: mínimo 8 (ideal 12+), sem regras de composição arbitrárias, checar contra vazadas (HIBP — no Supabase: *Leaked password protection*), máx. ≥ 64 caracteres.
- Hash: **Argon2id** (preferido) ou bcrypt (cost ≥ 12) / scrypt. Nunca MD5/SHA-x puro. PHP: `password_hash(PASSWORD_ARGON2ID)` + `password_verify`.
- Mensagens genéricas: "E-mail ou senha inválidos"; recuperação de senha não revela se o e-mail existe.
- MFA disponível para contas administrativas.
- Tokens de reset/convite: aleatórios (CSPRNG ≥ 128 bits), uso único, expiração curta, armazenados como hash.

## 7. Autorização e RBAC (A01 / ASVS V8)
- **Negar por padrão.** Toda rota/ação/consulta verifica *quem* e *pode o quê sobre qual recurso* — no servidor.
- Esconder botão no front-end não é autorização.
- Supabase: **RLS habilitada em toda tabela do schema `public`**; policies por `auth.uid()`; papéis em tabela própria (ex.: `admins`) consultada por função `SECURITY DEFINER` estável; nunca confiar em `user_metadata` (editável pelo usuário) para papel — use `app_metadata` ou tabela.
- Colunas sensíveis (preço, status de verificação, comissão): impeça update pelo usuário via trigger/policy/`GRANT` por coluna.
- Previna IDOR: consulte sempre com filtro de dono (`where owner_id = auth.uid()`), não só por `id`.
- Teste: para cada papel, tente ler/alterar recurso de outro usuário — deve falhar.

## 8. Sessões e cookies (ASVS V7)
- Cookies de sessão: `HttpOnly; Secure; SameSite=Lax|Strict; Path=/`; prefixo `__Host-` quando possível.
- Regenerar ID de sessão no login e na elevação de privilégio; invalidar no logout (servidor).
- Expiração ociosa e absoluta. Não colocar tokens em URL.
- `localStorage` é legível por qualquer XSS: aceitável para o access token curto do Supabase SPA **somente** com CSP forte; prefira `@supabase/ssr` com cookies em apps com servidor.

## 9. Criptografia e dados sensíveis (A02 / ASVS V11, V14)
- TLS sempre (HSTS `max-age=63072000; includeSubDomains`).
- Use bibliotecas padrão (WebCrypto, libsodium, `crypto` do Node); AES-256-GCM; nunca crie algoritmo próprio; nunca reutilize IV/nonce.
- Aleatoriedade: `crypto.randomUUID()`/`crypto.getRandomValues()`/`random_bytes()`. Nunca `Math.random()` para segurança.
- Minimize coleta (LGPD): só o necessário, com finalidade; dados de saúde são **sensíveis** — acesso restrito, logs sem conteúdo clínico.

## 10. Segredos e variáveis de ambiente (A05 / ASVS V13)
- Segredos só em variáveis de ambiente do servidor/secret manager. Nunca no Git, no bundle do front-end ou em logs.
- Next.js: só `NEXT_PUBLIC_*` vai ao navegador — nunca prefixe segredo com isso. Vite: `VITE_*` idem.
- Supabase: navegador recebe **somente** URL + publishable/anon key. `service_role`/`sb_secret_*` só em Edge Functions/servidor.
- `.env` no `.gitignore`; mantenha `.env.example` sem valores. Gitleaks roda na auditoria e no CI.
- Vazou? **Rotacione primeiro**, depois limpe o histórico.

## 11. Vazamento de informação e tratamento de erros (A09 / ASVS V16)
- Usuário vê mensagem genérica + ID de correlação; detalhes (stack, SQL, caminho) só no log do servidor.
- Desative modo debug, listagem de diretórios e source maps públicos em produção.
- Logs estruturados com: quem, o quê, quando, resultado — para login, falha de login, mudança de permissão, ações administrativas. **Sem** senhas, tokens, dados de saúde/cartão.
- Remova cabeçalhos `X-Powered-By`/`Server` detalhados.

## 12. Rate limiting e força bruta (ASVS V6.3)
- Limite por IP **e** por conta em login, cadastro, reset de senha, OTP, e endpoints caros.
- Atraso progressivo/bloqueio temporário; CAPTCHA (Turnstile/hCaptcha) após N falhas.
- Supabase: configurar *Rate Limits* e *CAPTCHA* em Authentication; Edge Functions: limitar com Upstash/Redis ou WAF.
- Responda 429 com `Retry-After`.

## 13. Upload de arquivos (ASVS V5)
- Allowlist de extensão **e** de tipo real (magic bytes); limite de tamanho; renomeie (UUID); não use o nome do cliente em caminhos.
- Armazene fora do webroot / em bucket privado (Supabase Storage com policies); sirva com `Content-Disposition: attachment` e `X-Content-Type-Options: nosniff`.
- Reprocessar imagens (remove EXIF/payloads); nunca aceitar SVG/HTML de usuário para exibição inline.
- URLs assinadas com expiração curta para arquivos privados.

## 14. APIs REST (OWASP API Security Top 10)
- Autenticação em toda rota não pública; autorização por objeto (BOLA) e por propriedade (mass assignment: aceite só campos permitidos).
- Paginação com limite máximo; filtros por allowlist.
- CORS restrito a origens conhecidas; nunca `*` com credenciais.
- Versão na URL ou header; respostas sem campos internos.
- Idempotência em pagamentos (chave de idempotência).

## 15. Dependências e cadeia de suprimentos (A06/A08)
- Lockfile versionado; `npm ci` em CI; versões fixas.
- `npm audit`, OSV-Scanner, Trivy e Dependabot ativos. Avalie pacote novo: manutenção, downloads, mantenedores, scripts de `postinstall`.
- Scripts de CDN com SRI. Prefira menos dependências.

## 16. Cabeçalhos de segurança (produção)
`Content-Security-Policy`, `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`, `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy` mínimo, `X-Frame-Options: DENY` (ou `frame-ancestors 'none'`), `Cross-Origin-Opener-Policy: same-origin`.
GitHub Pages não permite cabeçalhos customizados: use `<meta http-equiv="Content-Security-Policy">` (não cobre `frame-ancestors`) ou migre para host com cabeçalhos (Vercel `vercel.json`, Netlify `_headers`, Cloudflare).

## Referências
- OWASP Top 10: https://owasp.org/Top10/
- OWASP ASVS 5.0: https://owasp.org/www-project-application-security-verification-standard/
- OWASP Cheat Sheet Series: https://cheatsheetseries.owasp.org/
- OWASP API Security Top 10: https://owasp.org/API-Security/
- Supabase RLS: https://supabase.com/docs/guides/database/postgres/row-level-security
