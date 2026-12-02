;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;;; 1. Identidade & Comportamento Geral
(setq user-full-name "Sergio Dobri"
      user-mail-address "sergiodobri@gmail.com" ; Usado pelo Magit e e-mail
      ring-bell-function 'ignore                ; Desativa alertas sonoros e visuais
      confirm-kill-emacs nil                    ; Fecha o Emacs sem pedir confirmação
      confirm-kill-processes nil)               ; Encerra processos em segundo plano sem perguntar

;; Salva automaticamente os arquivos modificados antes de sair
(add-hook 'kill-emacs-query-functions
          (lambda () (save-some-buffers t) t))

;; Inicia todas as janelas (frames) maximizadas
(add-to-list 'default-frame-alist '(fullscreen . maximized))

;;; 2. Aparência, Tema & Dashboard
(setq doom-theme 'doom-one
      doom-font (font-spec :family "Nerdwand Mono" :size 16))

;; Banner ASCII do Dashboard ("( :doom emacs )" em branco e vermelho)
(defun my/dashboard-ascii-banner ()
  "Devolve o banner com \":doom\" em vermelho e o restante em branco."
  (concat
   (propertize "( " 'face '(:foreground "#ffffff"))
   (propertize ":doom" 'face '(:foreground "#ff5555" :weight bold))
   (propertize " emacs )" 'face '(:foreground "#ffffff"))))

(setq fancy-splash-image nil
      +dashboard-ascii-banner-fn #'my/dashboard-ascii-banner)

;; Configuração da Modeline (barra inferior)
(after! doom-modeline
  (setq doom-modeline-icon t                    ; Habilita ícones na modeline
        doom-modeline-major-mode-icon t         ; Exibe o ícone do tipo de arquivo atual
        doom-modeline-major-mode-color-icon t)) ; Colore o ícone do arquivo

;; Ícone oficial do Astro (Devicon)
(after! nerd-icons
  (add-to-list 'nerd-icons-extension-icon-alist
               '("astro" nerd-icons-devicon "nf-dev-astro" :face nerd-icons-orange))
  (add-to-list 'nerd-icons-mode-icon-alist
               '(astro-ts-mode nerd-icons-devicon "nf-dev-astro" :face nerd-icons-orange)))

;;; 3. Cursor (Evil Mode - GUI & Terminal)
(after! evil
  (setq evil-default-state-cursor '(box "#b6e63e")   ; Padrão (bloco verde)
        evil-normal-state-cursor '(box "#b6e63e")    ; Modo Normal (bloco verde)
        evil-insert-state-cursor '(bar "#66d9ef")    ; Modo Inserção (barra ciano)
        evil-visual-state-cursor '(box "#e2c770")    ; Modo Visual (bloco amarelo)
        evil-replace-state-cursor '(box "#fb2874")   ; Modo Substituição (bloco rosa)
        evil-operator-state-cursor '(box "#fb2874")) ; Modo Operador (bloco rosa)

  ;; Habilita a mudança de cor e formato do cursor quando rodar no terminal
  (unless (display-graphic-p)
    (require 'evil-terminal-cursor-changer)
    (evil-terminal-cursor-changer-activate)))

;;; 4. Navegação & Arquivos Ignorados
;; Oculta .DS_Store e node_modules no Dired
(after! dired-x
  (setq dired-omit-files
        (concat dired-omit-files "\\|^\\.DS_Store$\\|^\\.?node_modules$")))
(add-hook 'dired-mode-hook #'dired-omit-mode)

;; Ignora .DS_Store e node_modules nas buscas de projeto
(after! projectile
  (add-to-list 'projectile-globally-ignored-files ".DS_Store")
  (add-to-list 'projectile-globally-ignored-directories "node_modules")
  (add-to-list 'projectile-globally-ignored-directories ".node_modules"))

;; Oculta também no autocompletar de arquivos (find-file / SPC .)
(setq completion-ignored-extensions
      (append completion-ignored-extensions '(".DS_Store" "node_modules/" ".node_modules/")))

;;; 5. Linguagens & Tree-sitter (Astro, TS, TSX)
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

;;; 6. LSP-Mode, Tailwind CSS v4 & Biome
(after! lsp-mode
  ;; Interface limpa e minimalista
  (setq lsp-headerline-breadcrumb-enable nil
        lsp-ui-doc-enable nil
        lsp-ui-sideline-enable nil
        lsp-lens-enable nil
        lsp-idle-delay 0.2
        lsp-biome-add-on-mode t)) ; Roda Biome LSP em paralelo com astro-ls, ts-ls e tailwind

;; Resolve o caminho do TypeScript SDK (local do projeto ou global) para o astro-ls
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

;; Tailwind CSS v4
(use-package! lsp-tailwindcss
  :after lsp-mode
  :init
  (setq lsp-tailwindcss-add-on-mode t) ; Roda em paralelo com astro-ls, ts-ls e biome
  :config
  (add-to-list 'lsp-language-id-configuration '(astro-ts-mode . "astro"))
  (add-to-list 'lsp-tailwindcss-major-modes 'astro-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'tsx-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'typescript-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'web-mode))

;;; 7. Formatação & Auto-fix (Apheleia + BiomeJS)
(after! apheleia
  (setf (alist-get 'biome apheleia-formatters)
        '("apheleia-npx" "biome" "check" "--write" "--stdin-file-path" filepath))

  ;; BiomeJS para Astro, JS, TS, TSX, JSON e CSS (HTML excluído por suporte ainda limitado)
  (setf (alist-get 'astro-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'typescript-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'tsx-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'js-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'json-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'css-ts-mode apheleia-mode-alist) 'biome)

  ;; Prettier apenas para Markdown
  (setf (alist-get 'markdown-mode apheleia-mode-alist) 'prettier))

;;; 8. Autocompletar & Snippets (Company + Yasnippet)
(after! yasnippet
  (define-key yas-minor-mode-map (kbd "TAB") yas-maybe-expand)
  (define-key yas-minor-mode-map (kbd "<tab>") yas-maybe-expand))

(after! company
  (setq +company-backend-alist
        '((text-mode (:separate company-dabbrev company-yasnippet))
          (prog-mode (:separate company-capf company-yasnippet))
          (conf-mode (:separate company-capf company-dabbrev-code company-yasnippet)))))

;;; 9. Atalhos Customizados (Leader & Modo Normal)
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

;; Navegação entre diagnósticos/erros no Modo Normal (estilo Vim)
;; (`gd`, `gr` e `K` mantêm o padrão +lookup do Doom)
(map! :n "[ d" #'flycheck-previous-error
      :n "] d" #'flycheck-next-error)
