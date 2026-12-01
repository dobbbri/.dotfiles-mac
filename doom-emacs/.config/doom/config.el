;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Tema minimalista e fonte
(setq doom-theme 'doom-one)
(setq doom-font (font-spec :family "Nerdwand Mono" :size 16))

;; no audible or visual bell when emacs is mad
(setq ring-bell-function 'ignore)

;; Disable general exit confirmation (overrides Doom's default)
(setq confirm-kill-emacs nil)

;; Skip confirmation for running background processes
(setq confirm-kill-processes nil)

;; Auto-save modified file-visiting buffers before exiting
(add-hook 'kill-emacs-query-functions
          (lambda () (save-some-buffers t) t))

;; --- BANNER DO DASHBOARD: "DOOM EMACS" (ASCII puro, igual no terminal e na GUI) ---
(defun my/doom-dashboard-banner ()
  "Insere o banner \"DOOM EMACS\" centralizado no dashboard."
  (let* ((banner
          '(" ____   ___   ___  __  __   _____ __  __    _    ____ ____"
            "|  _ \\ / _ \\ / _ \\|  \\/  | | ____|  \\/  |  / \\  / ___/ ___|"
            "| | | | | | | | | | |\\/| | |  _| | |\\/| | / _ \\| |   \\___ \\"
            "| |_| | |_| | |_| | |  | | | |___| |  | |/ ___ \\ |___ ___) |"
            "|____/ \\___/ \\___/|_|  |_| |_____|_|  |_/_/   \\_\\____|____/"))
         (width (apply #'max (mapcar #'length banner)))
         (start (point)))
    (dolist (line banner)
      (insert (+doom-dashboard--center
               +doom-dashboard--width
               (concat line (make-string (- width (length line)) ?\s)))
              "\n"))
    (put-text-property start (point) 'face 'doom-dashboard-banner)))

;; Substitui o widget padrão (imagem na GUI, logo ASCII no terminal) pelo nosso,
;; que ignora `fancy-splash-image' e vale para os dois modos. Usamos advice em vez
;; de mexer em `+doom-dashboard-functions', que ainda não existe quando este
;; arquivo é carregado; o advice é aplicado assim que a função for definida.
(advice-add #'doom-dashboard-widget-banner :override #'my/doom-dashboard-banner)


;; --- 1. ASTRO & GRAMÁTICAS TREE-SITTER ---
(after! treesit
  (setq treesit-language-source-alist
        `((astro      ,(concat "https://github.com" "/" "virchau13/tree-sitter-astro"))
          (css        ,(concat "https://github.com" "/" "tree-sitter/tree-sitter-css"))
          (javascript ,(concat "https://github.com" "/" "tree-sitter/tree-sitter-javascript") "master" "src")
          (json       ,(concat "https://github.com" "/" "tree-sitter/tree-sitter-json"))
          (html       ,(concat "https://github.com" "/" "tree-sitter/tree-sitter-html"))
          (tsx        ,(concat "https://github.com" "/" "tree-sitter/tree-sitter-typescript") "master" "tsx/src")
          (typescript ,(concat "https://github.com" "/" "tree-sitter/tree-sitter-typescript") "master" "typescript/src"))))

(use-package! astro-ts-mode
  :mode "\\.astro\\'"
  :hook (astro-ts-mode . lsp-deferred))

;; Garante que TSX/React e TypeScript usem os modos Tree-sitter nativos
(add-to-list 'auto-mode-alist '("\\.tsx\\'" . tsx-ts-mode))
(add-to-list 'auto-mode-alist '("\\.ts\\'" . typescript-ts-mode))

;; --- 2. LSP-MODE (ENXUTO) + TAILWINDCSS V4 + BIOME LSP ---
(after! lsp-mode
  ;; Interface limpa e minimalista
  (setq lsp-headerline-breadcrumb-enable nil
        lsp-ui-doc-enable nil
        lsp-ui-sideline-enable nil
        lsp-lens-enable nil
        lsp-idle-delay 0.2)

  ;; Permite que o Biome LSP rode em paralelo com astro-ls, ts-ls e tailwindcss
  (setq lsp-biome-add-on-mode t)

  )

;; Resolve o caminho do TypeScript SDK (local do projeto ou global) para o astro-ls.
;; Roda ao abrir cada buffer Astro (antes do lsp-deferred), e não ao carregar o
;; lsp-mode, quando ainda não existe workspace. O `npm root -g' é cacheado.
(defvar my/npm-global-tsdk 'unset
  "Cache do caminho global do TypeScript SDK (nil se não encontrado).")

(defun my/npm-global-tsdk ()
  (when (eq my/npm-global-tsdk 'unset)
    (setq my/npm-global-tsdk
          (let* ((root (string-trim (shell-command-to-string "npm root -g")))
                 (dir (expand-file-name "typescript/lib" root)))
            (and (file-directory-p dir) dir))))
  my/npm-global-tsdk)

(defun my/astro-set-tsdk ()
  (let* ((root (or (doom-project-root) default-directory))
         (local (expand-file-name "node_modules/typescript/lib" root)))
    (setq lsp-astro-tsdk
          (if (file-directory-p local) local (my/npm-global-tsdk)))))

(add-hook 'astro-ts-mode-hook #'my/astro-set-tsdk -90)

(use-package! lsp-tailwindcss
  :after lsp-mode
  :init
  ;; Permite rodar o Tailwind v4 em paralelo com astro-ls, ts-ls e biome
  (setq lsp-tailwindcss-add-on-mode t)
  :config
  (add-to-list 'lsp-language-id-configuration '(astro-ts-mode . "astro"))
  (add-to-list 'lsp-tailwindcss-major-modes 'astro-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'tsx-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'typescript-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'web-mode))

;; --- 3. FORMATAÇÃO + AUTO-FIX & IMPORTS (100% BIOMEJS) ---
(after! apheleia
  (setf (alist-get 'biome apheleia-formatters)
        '("apheleia-npx" "biome" "check" "--write" "--stdin-file-path" filepath))

  ;; BiomeJS para Astro, JS, TS, TSX, JSON e CSS (HTML fica de fora: suporte do Biome ainda é limitado)
  (setf (alist-get 'astro-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'typescript-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'tsx-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'js-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'json-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'css-ts-mode apheleia-mode-alist) 'biome)

  ;; Prettier apenas para Markdown
  (setf (alist-get 'markdown-mode apheleia-mode-alist) 'prettier))

;; --- 4. SNIPPETS (YASNIPPET + EVIL) ---
(after! yasnippet
  (define-key yas-minor-mode-map (kbd "TAB") yas-maybe-expand)
  (define-key yas-minor-mode-map (kbd "<tab>") yas-maybe-expand))

(after! company
  (setq +company-backend-alist
        '((text-mode (:separate company-dabbrev company-yasnippet))
          (prog-mode (:separate company-capf company-yasnippet))
          (conf-mode (:separate company-capf company-dabbrev-code company-yasnippet)))))

;; --- 5. ATALHOS CUSTOMIZADOS (EVIL + LSP-MODE) ---
(map! :leader
      (:prefix ("c" . "code")
       :desc "Formatar e corrigir (Biome)"      "f" #'+format/buffer
       :desc "Code Actions (Auto-fix/Imports)"  "a" #'lsp-execute-code-action
       :desc "Renomear símbolo no projeto"      "r" #'lsp-rename
       :desc "Organizar imports"                "o" #'lsp-organize-imports
       :desc "Reiniciar servidores LSP"         "R" #'lsp-workspace-restart)

      (:prefix ("f" . "file")
       :desc "Buscar arquivo no projeto"        "f" #'projectile-find-file
       :desc "Arquivos recentes"                "r" #'recentf-open-files
       :desc "Alternar último arquivo"          "l" #'evil-switch-to-windows-last-buffer)

      :desc "Buscar texto no projeto"           "/" #'+default/search-project
      :desc "Alternar entre buffers abertos"    "," #'switch-to-buffer)

;; Atalhos diretos no Modo Normal (estilo Vim)
;; `g d', `g r' e `K' ficam com o padrão do Doom (+lookup), que usa o LSP quando
;; ativo e cai para outros backends nos demais buffers.
(map! :n "[ d" #'flycheck-previous-error
      :n "] d" #'flycheck-next-error)
