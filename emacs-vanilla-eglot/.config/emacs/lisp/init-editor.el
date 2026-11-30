;;; init-editor.el --- Edição: pares, snippets, flymake, magit, terminal -*- lexical-binding: t; -*-

;;; Commentary:

;; Ferramentas gerais de edição: pares de delimitadores, snippets, fold, checagem de
;; sintaxe (Flymake), avaliação de elisp com overlay, Git (magit), terminal (vterm) e ibuffer.

;;; Code:

;;;; Pares de delimitadores (default +smartparens)
(use-package smartparens
  :demand t
  :config
  (require 'smartparens-config)
  (smartparens-global-mode 1))

;;;; Snippets
(use-package yasnippet
  :demand t
  :config (yas-global-mode 1))

(use-package yasnippet-snippets
  :after yasnippet)

;;;; Fold (hideshow; `za', `zo', `zc' do evil usam o hideshow)
(use-package hideshow
  :ensure nil
  :hook (prog-mode . hs-minor-mode))

;;;; Checagem de sintaxe (Flymake: é o que o Eglot usa para os diagnósticos do LSP)
;; O Eglot liga o Flymake nos buffers que gerencia; aqui só o elisp (que tem checker
;; próprio). O lint de JS/TS, se você quiser, vem de um servidor (ex.: ESLint via rass).
(use-package flymake
  :ensure nil
  :hook (emacs-lisp-mode . flymake-mode)
  :custom (flymake-fringe-indicator-position 'right-fringe))

(defun my/flymake-desligar ()
  "Desliga o flymake no buffer atual."
  (flymake-mode -1))

;; O *scratch* não é um arquivo: não há o que checar.
(add-hook 'lisp-interaction-mode-hook #'my/flymake-desligar)

;;;; Avaliação de elisp com overlay (eval +overlay)
(use-package eros
  :hook (emacs-lisp-mode . eros-mode))

;;;; Git
(use-package magit
  :commands (magit-status magit-blame-addition magit-log-current magit-diff-unstaged)
  :custom
  (magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1))

;;;; Terminal
;; O vterm compila um módulo nativo: precisa de cmake e libtool
;; (macOS: `sudo port install cmake libtool'; Fedora: `sudo dnf install cmake libtool').
(use-package vterm
  :commands vterm
  :custom (vterm-max-scrollback 10000))

;;;; ibuffer
(keymap-global-set "<remap> <list-buffers>" #'ibuffer)

(provide 'init-editor)
;;; init-editor.el ends here
