;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;;; Tree-sitter (nativo, Emacs 31)
(after! treesit
  ;; Pergunta antes de instalar uma gramática ausente
  (setq treesit-auto-install-grammar 'ask)
  ;; Repositórios usados para compilar as gramáticas
  (dolist (grammar
           '((astro      "https://github.com/virchau13/tree-sitter-astro")
             (typescript "https://github.com/tree-sitter/tree-sitter-typescript" "master" "typescript/src")
             (tsx        "https://github.com/tree-sitter/tree-sitter-typescript" "master" "tsx/src")
             (javascript "https://github.com/tree-sitter/tree-sitter-javascript" "master" "src")
             (css        "https://github.com/tree-sitter/tree-sitter-css")
             (html       "https://github.com/tree-sitter/tree-sitter-html")
             (json       "https://github.com/tree-sitter/tree-sitter-json")))
    (setf (alist-get (car grammar) treesit-language-source-alist)
          (cdr grammar))))

;;; Astro
(use-package! astro-ts-mode
  :mode "\\.astro\\'"
  :config
  ;; Inicia o astro-ls depois de carregar as variáveis locais
  (add-hook 'astro-ts-mode-local-vars-hook #'lsp! 'append))

;;; LSP
(after! lsp-mode
  (setq lsp-auto-guess-root t
        lsp-idle-delay 0.2
        lsp-headerline-breadcrumb-enable nil
        lsp-lens-enable nil
        lsp-ui-doc-enable nil
        lsp-ui-sideline-enable t))

;;; Tailwind
(use-package! lsp-tailwindcss
  :defer t
  :init
  ;; Roda junto com ts-ls e astro-ls
  (setq lsp-tailwindcss-add-on-mode t)
  :config
  (dolist (mode '(astro-ts-mode typescript-ts-mode tsx-ts-mode))
    (add-to-list 'lsp-tailwindcss-major-modes mode)))

;;; Formatação (Prettier via Apheleia)
(after! apheleia
  (setf (alist-get 'prettier-astro apheleia-formatters)
        '("apheleia-npx" "prettier" "--stdin-filepath" filepath "--parser=astro"))
  (setf (alist-get 'astro-ts-mode apheleia-mode-alist) 'prettier-astro)
  (dolist (mode '(js-ts-mode typescript-ts-mode tsx-ts-mode json-ts-mode css-mode))
    (setf (alist-get mode apheleia-mode-alist) 'prettier)))

;;; Change cursor shape and color in terminal
(unless (display-graphic-p)
  (require 'evil-terminal-cursor-changer)
  (evil-terminal-cursor-changer-activate))
