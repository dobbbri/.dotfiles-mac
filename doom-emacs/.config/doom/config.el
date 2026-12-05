;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Gramáticas Tree-sitter instaladas pelo install.sh (fora do Doom; mesmo caminho de TS_DIR).
;; Registrado logo no início, antes de qualquer *-ts-mode ser ativado na inicialização.
(require 'treesit nil t)
(when (boundp 'treesit-extra-load-path)
  (add-to-list 'treesit-extra-load-path (expand-file-name "~/.local/share/tree-sitter")))

;;; 1. Identidade & Comportamento Geral
(setq user-full-name "Sergio Dobri"
      user-mail-address "sergiodobri@gmail.com" ; Usado pelo Magit e e-mail
      ring-bell-function 'ignore                ; Desativa alertas sonoros e visuais
      confirm-kill-emacs nil                    ; Fecha o Emacs sem pedir confirmação
      confirm-kill-processes nil)               ; Encerra processos em segundo plano sem perguntar

;; Salva automaticamente os arquivos modificados antes de sair
(defun my/save-all-buffers-on-exit ()
  (save-some-buffers t)
  t)

(add-hook 'kill-emacs-query-functions #'my/save-all-buffers-on-exit)

;; emacsclient/daemon: `C-x C-c' e `:q' num frame cliente só fecham o frame e o
;; `kill-emacs' (hook acima) não roda; então salva os arquivos ao fechar o frame.
(add-hook 'delete-frame-functions (lambda (_frame) (save-some-buffers t)))

;; Remove a mensagem "When done with this frame, type C-x #" dos frames cliente
(after! server
  (setq server-client-instructions nil))

;; Daemon sempre ligado: limpa buffers parados (padrão: 3 dias) para poupar RAM
(use-package! midnight
  :config
  (setq clean-buffer-list-delay-general 3)
  (midnight-mode 1))

;; Inicia todas as janelas (frames) maximizadas (vale também para `emacsclient -c')
(add-to-list 'default-frame-alist '(fullscreen . maximized))

;;; 2. Aparência, Tema & Dashboard
(setq doom-theme 'doom-one
      doom-font (font-spec :family "Nerdwand Mono" :size 16))

;; Banner ASCII do Dashboard ("( :doom emacs )" em branco e vermelho)
(defun my/dashboard-ascii-banner ()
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
  (setq evil-default-cursor '(box "#b6e63e")         ; Padrão (bloco verde)
        evil-normal-state-cursor '(box "#b6e63e")    ; Modo Normal (bloco verde)
        evil-insert-state-cursor '(bar "#66d9ef")    ; Modo Inserção (barra ciano)
        evil-visual-state-cursor '(box "#e2c770")    ; Modo Visual (bloco amarelo)
        evil-replace-state-cursor '(box "#fb2874")   ; Modo Substituição (bloco rosa)
        evil-operator-state-cursor '(box "#fb2874")) ; Modo Operador (bloco rosa)

  ;; Habilita a mudança de cor e formato do cursor em frames de terminal.
  ;; No daemon não há frame ao iniciar (`display-graphic-p' seria sempre nil),
  ;; então a checagem roda a cada frame criado por `emacsclient -t'.
  (defun my/activate-terminal-cursor (&optional frame)
    (with-selected-frame (or frame (selected-frame))
      (unless (display-graphic-p)
        (require 'evil-terminal-cursor-changer)
        (evil-terminal-cursor-changer-activate))))
  (add-hook 'after-make-frame-functions #'my/activate-terminal-cursor)
  (unless (daemonp)
    (my/activate-terminal-cursor)))

;;; 4. Navegação & Arquivos Ignorados
;; Oculta .DS_Store e node_modules no Dired
(after! dired-x
  (setq dired-omit-files
        (concat dired-omit-files "\\|^\\.DS_Store$\\|^\\.?node_modules$")))
(add-hook 'dired-mode-hook #'dired-omit-mode)

;; Ignora .DS_Store e node_modules nas buscas de projeto
(after! projectile
  (add-to-list 'projectile-globally-ignored-files ".DS_Store")
  (add-to-list 'projectile-globally-ignored-directories "node_modules"))

;; Oculta também no autocompletar de arquivos (find-file / SPC .)
(setq completion-ignored-extensions
      (append completion-ignored-extensions '(".DS_Store" "node_modules/" ".node_modules/")))

;;; 5. Linguagens & Tree-sitter (Astro, TS, TSX)
;; Gramáticas: instaladas pelo install.sh em ~/.local/share/tree-sitter
;; (`./install.sh grammars' repete só essa etapa; ou M-x treesit-install-language-grammar).
(after! treesit
  (setq treesit-language-source-alist
        '((astro      "https://github.com/virchau13/tree-sitter-astro")
          (css        "https://github.com/tree-sitter/tree-sitter-css")
          (javascript "https://github.com/tree-sitter/tree-sitter-javascript" "master" "src")
          (json       "https://github.com/tree-sitter/tree-sitter-json")
          (html       "https://github.com/tree-sitter/tree-sitter-html")
          (bash       "https://github.com/tree-sitter/tree-sitter-bash")
          (yaml       "https://github.com/tree-sitter-grammars/tree-sitter-yaml")
          (markdown        "https://github.com/tree-sitter-grammars/tree-sitter-markdown" "split_parser" "tree-sitter-markdown/src")
          (markdown-inline "https://github.com/tree-sitter-grammars/tree-sitter-markdown" "split_parser" "tree-sitter-markdown-inline/src")
          (tsx        "https://github.com/tree-sitter/tree-sitter-typescript" "master" "tsx/src")
          (typescript "https://github.com/tree-sitter/tree-sitter-typescript" "master" "typescript/src"))))

;; Markdown com Tree-sitter: `markdown-ts-mode' é nativo no Emacs 31 e já
;; associa .md/.markdown/.mdx sozinho (com fallback se faltar gramática).
;; Requer as gramáticas `markdown' e `markdown-inline':
;;   M-x treesit-install-language-grammar RET markdown RET
;;   M-x treesit-install-language-grammar RET markdown-inline RET
;; O remap só é ativado quando as duas gramáticas estão instaladas, para
;; não quebrar o modo Markdown atual caso falte alguma.
(require 'treesit nil t)
(when (and (fboundp 'treesit-ready-p)
           (treesit-ready-p 'markdown t)
           (treesit-ready-p 'markdown-inline t))
  (add-to-list 'major-mode-remap-alist '(markdown-mode . markdown-ts-mode))
  (add-to-list 'major-mode-remap-alist '(gfm-mode . markdown-ts-mode)))

(use-package! astro-ts-mode
  :mode "\\.astro\\'"
  :hook (astro-ts-mode . lsp-deferred))

;; Garante que TSX/React e TypeScript usem os modos Tree-sitter nativos
(add-to-list 'auto-mode-alist '("\\.tsx\\'" . tsx-ts-mode))
(add-to-list 'auto-mode-alist '("\\.ts\\'" . typescript-ts-mode))

;; Flycheck: sem checker para Markdown (markdown-ts-mode) nem para o *scratch*
;; (lisp-interaction-mode); evita o aviso "no syntax checker" nesses buffers.
(after! flycheck
  (setq flycheck-global-modes '(not markdown-ts-mode lisp-interaction-mode)))

;;; 6. LSP-Mode, Tailwind CSS v4 & Biome
(after! lsp-mode
  ;; Interface limpa e minimalista
  (setq lsp-headerline-breadcrumb-enable nil
        lsp-ui-doc-enable nil
        lsp-ui-sideline-enable nil
        lsp-lens-enable nil
        lsp-idle-delay 0.2
        lsp-keep-workspace-alive nil ; Encerra os servidores ao fechar o último buffer do projeto (daemon)
        lsp-auto-guess-root t        ; Usa a raiz do projeto (projectile) em vez de perguntar a cada projeto novo
        lsp-biome-add-on-mode t) ; Roda Biome LSP em paralelo com astro-ls, ts-ls e tailwind

  ;; Associa o modo Tree-sitter do Astro ao language id do astro-ls
  (add-to-list 'lsp-language-id-configuration '(astro-ts-mode . "astro")))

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

(defun my/astro-initialization-options ()
  "Opções de inicialização do astro-ls com o TypeScript SDK local ou global.
Substitui `lsp-astro--get-initialization-options', que só procura em
<raiz-do-workspace>/node_modules e não tem fallback global."
  (let* ((local-root (locate-dominating-file default-directory
                                             "node_modules/typescript/lib"))
         (tsdk (if local-root
                   (expand-file-name "node_modules/typescript/lib" local-root)
                 (my/npm-global-tsdk))))
    (if tsdk
        `(:typescript (:tsdk ,tsdk))
      (lsp-warn "Não foi possível localizar o TypeScript SDK para o astro-ls"))))

(after! lsp-astro
  (advice-add 'lsp-astro--get-initialization-options
              :override #'my/astro-initialization-options))

;; Tailwind CSS v4
(use-package! lsp-tailwindcss
  :after lsp-mode
  :init
  (setq lsp-tailwindcss-add-on-mode t) ; Roda em paralelo com astro-ls, ts-ls e biome
  :config
  (add-to-list 'lsp-tailwindcss-major-modes 'astro-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'tsx-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'typescript-ts-mode)
  (add-to-list 'lsp-tailwindcss-major-modes 'web-mode))

;;; 7. Formatação (Apheleia + BiomeJS)
;; Usa o Apheleia (e não o formatador do LSP) como formatador oficial no save.
(setq +format-with-lsp nil)

(after! apheleia
  ;; Usa o formatador `biome' que já vem no Apheleia (biome format).
  ;; Correções automáticas ficam em `SPC c a' (code actions do LSP).

  ;; BiomeJS para Astro, JS, TS, TSX, JSON e CSS (HTML excluído por suporte ainda limitado)
  (setf (alist-get 'astro-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'typescript-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'tsx-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'js-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'json-ts-mode apheleia-mode-alist) 'biome)
  (setf (alist-get 'css-ts-mode apheleia-mode-alist) 'biome)

  ;; Prettier apenas para Markdown (`markdown-ts-mode' não deriva de `markdown-mode';
  ;; mantém as duas entradas para o caso de a gramática não estar instalada)
  (setf (alist-get 'markdown-ts-mode apheleia-mode-alist) 'prettier)
  (setf (alist-get 'markdown-mode apheleia-mode-alist) 'prettier)
  (setf (alist-get 'gfm-mode apheleia-mode-alist) 'prettier))

;;; 8. Atalhos Customizados (Leader & Modo Normal)
(map! :leader
      (:prefix ("c" . "code")
       :desc "Formatar (Biome)"                    "f" #'+format/buffer
       :desc "Code Actions (Auto-fix/Imports)"  "a" #'lsp-execute-code-action
       :desc "Renomear símbolo no projeto"      "r" #'lsp-rename
       :desc "Organizar imports"                "o" #'lsp-organize-imports
       :desc "Reiniciar servidores LSP"         "R" #'lsp-workspace-restart)

      (:prefix ("f" . "file")
       :desc "Arquivos recentes"                "r" #'recentf-open-files
       :desc "Alternar último arquivo"          "l" #'evil-switch-to-windows-last-buffer)

      :desc "Buscar texto no projeto"           "/" #'+default/search-project
      :desc "Alternar entre buffers abertos"    "," #'switch-to-buffer)

;; Navegação entre diagnósticos/erros no Modo Normal (estilo Vim)
;; (`gd`, `gr` e `K` mantêm o padrão +lookup do Doom)
(map! :n "[ d" #'flycheck-previous-error
      :n "] d" #'flycheck-next-error)
