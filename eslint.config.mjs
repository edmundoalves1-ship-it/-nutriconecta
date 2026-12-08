// ESLint: qualidade + segurança (XSS via innerHTML, eval, regex perigosas etc.)
import js from '@eslint/js';
import globals from 'globals';
import security from 'eslint-plugin-security';
import noUnsanitized from 'eslint-plugin-no-unsanitized';
import html from 'eslint-plugin-html';

export default [
  { ignores: ['node_modules/**', 'reports/**', '.claude/skills/**', 'dist/**', 'coverage/**'] },
  js.configs.recommended,
  security.configs.recommended,
  {
    files: ['**/*.html', '**/*.js', '**/*.mjs'],
    plugins: { html, 'no-unsanitized': noUnsanitized },
    languageOptions: {
      ecmaVersion: 'latest',
      sourceType: 'script',
      globals: { ...globals.browser, supabase: 'readonly' },
    },
    rules: {
      // XSS: toda atribuição a innerHTML/outerHTML/insertAdjacentHTML precisa ser revisada
      'no-unsanitized/property': 'error',
      'no-unsanitized/method': 'error',
      'no-eval': 'error',
      'no-implied-eval': 'error',
      'no-new-func': 'error',
      'no-script-url': 'error',
      eqeqeq: ['error', 'smart'],
      'no-unused-vars': ['warn', { args: 'none', caughtErrors: 'none' }],
      'no-empty': ['warn', { allowEmptyCatch: true }],
      // falsos positivos frequentes em código de front-end
      'security/detect-object-injection': 'off',
    },
  },
  {
    files: ['scripts/**/*.mjs', 'tests/**/*.mjs', 'eslint.config.mjs'],
    languageOptions: { sourceType: 'module', globals: { ...globals.node } },
    // caminhos vêm de código próprio (não de entrada do usuário); serve.mjs valida path traversal
    rules: { 'security/detect-non-literal-fs-filename': 'off' },
  },
];
