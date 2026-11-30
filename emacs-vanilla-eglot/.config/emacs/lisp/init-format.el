;;; init-format.el --- Formatação ao salvar com o Prettier (Apheleia) -*- lexical-binding: t; -*-

;;; Commentary:

;; O Apheleia formata ao salvar sem mover o cursor, usando o Prettier do projeto
;; (node_modules/.bin, via `apheleia-npx'). Só atua em projetos que têm configuração do
;; Prettier na raiz, para não reformatar com os padrões em código alheio. Para o Astro, o
;; projeto precisa do `prettier-plugin-astro' (e, para ordenar as classes do Tailwind, do
;; `prettier-plugin-tailwindcss') listados em `plugins' no .prettierrc. Não há lint: o
;; Prettier só formata.

;;; Code:

(defconst my/prettier-arquivos
  (rx "." (or "js" "jsx" "mjs" "cjs" "ts" "tsx" "mts" "cts"
              "json" "jsonc" "css" "scss" "astro" "html" "htm")
      eos)
  "Arquivos que o Prettier formata.")

(defconst my/prettier-configs
  '(".prettierrc" ".prettierrc.json" ".prettierrc.json5" ".prettierrc.yaml"
    ".prettierrc.yml" ".prettierrc.toml" ".prettierrc.js" ".prettierrc.cjs"
    ".prettierrc.mjs" "prettier.config.js" "prettier.config.cjs"
    "prettier.config.mjs" "prettier.config.ts")
  "Arquivos que indicam que o projeto usa o Prettier.")

(defun my/prettier-raiz ()
  "Raiz do projeto do buffer atual, ou nil se não houver projeto."
  (when-let* ((proj (project-current)))
    (project-root proj)))

(defun my/prettier-sem-config-p (&rest _)
  "Não deixa formatar arquivos do Prettier em projetos sem configuração dele."
  (and buffer-file-name
       (string-match-p my/prettier-arquivos buffer-file-name)
       (not (when-let* ((raiz (my/prettier-raiz)))
              (seq-some (lambda (f) (file-exists-p (expand-file-name f raiz)))
                        my/prettier-configs)))))

(use-package apheleia
  :demand t
  :config
  ;; Por nome de arquivo, vale em qualquer modo (js-ts-mode, typescript-ts-mode...).
  (add-to-list 'apheleia-mode-alist (cons my/prettier-arquivos 'prettier))
  (dolist (mode '(yaml-mode yaml-ts-mode))
    (setf (alist-get mode apheleia-mode-alist nil 'remove) nil))
  (add-hook 'apheleia-inhibit-functions #'my/prettier-sem-config-p)
  (apheleia-global-mode 1))                 ; (format +onsave)

(provide 'init-format)
;;; init-format.el ends here
