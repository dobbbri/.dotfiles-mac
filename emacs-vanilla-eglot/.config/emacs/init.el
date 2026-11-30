;;; init.el --- Configuração do Emacs (vanilla, baseada no Doom) -*- lexical-binding: t; -*-

;;; Commentary:

;; Variante Eglot + rass da config Emacs vanilla baseada no Doom (Emacs 31).
;; Cada assunto fica num módulo em lisp/; a ordem abaixo importa (cada módulo usa o
;; que os anteriores definem). Para testar de outra pasta:  emacs --init-directory <pasta>

;;; Code:

(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

(require 'init-package)    ; package.el, MELPA, use-package
(require 'init-core)       ; padrões sensatos (backups, recentf, scroll...) e `my/var'
(require 'init-env)        ; PATH, macOS (teclas Command) e clipboard do terminal
(require 'init-ui)         ; fonte, tema, modeline, números de linha
(require 'init-evil)       ; evil + evil-collection
(require 'init-keys)       ; SPC como leader (general + which-key)
(require 'init-completion) ; vertico, consult, company, projectile...
(require 'init-dired)      ; dired + dirvish
(require 'init-editor)     ; smartparens, snippets, flymake, magit, vterm
(require 'init-treesit)    ; gramáticas e modos tree-sitter
(require 'init-eglot)      ; Eglot (LSP embutido) + rass: vários servidores por buffer
(require 'init-format)     ; formatação ao salvar: Prettier (Apheleia)
(require 'init-langs)      ; elisp, markdown, indentação por linguagem
(require 'init-org)        ; Org-mode
(require 'init-bootstrap)  ; na primeira abertura, instala gramáticas, servidores LSP e o rass

;; Customize fica fora deste arquivo.
(when (file-exists-p custom-file)
  (load custom-file 'noerror 'nomessage))

;;; init.el ends here
