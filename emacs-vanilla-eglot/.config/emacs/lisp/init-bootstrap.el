;;; init-bootstrap.el --- Instala gramáticas, servidores LSP e o rass na primeira abertura -*- lexical-binding: t; -*-

;;; Commentary:

;; Faz o papel do Mason/nvim-treesitter do Neovim: depois de o Emacs abrir, instala o que
;; a config usa e ainda não existe, sem ação sua. Precisa de internet; as gramáticas
;; precisam de git e de um compilador C, os servidores npm do `node'/`npm' no PATH (o
;; install.sh instala o Node via nvm) e o rass de um Python 3.10+. Cada instalador também
;; é um comando (M-x).
;;
;;  - tree-sitter: as gramáticas de `my/treesit-languages' (init-treesit.el), 2 s depois
;;    de abrir. Cobre também o `astro-ts-mode', que não instala o que ele mesmo usa.
;;  - 5 s depois de abrir:
;;      * npm: astro-ls, typescript-language-server (+ typescript), json/css/html
;;        (vscode-langservers-extracted), Tailwind e Prettier, em ~/.local/bin.
;;      * rass: o multiplexador de servidores, num venv em ~/.local/share, com um link
;;        em ~/.local/bin; e os presets de rass-presets/ copiados para
;;        ~/.config/rassumfrassum/.

;;; Code:

(require 'cl-lib)
(require 'subr-x)

;;;; Gramáticas tree-sitter
(defun my/treesit-install-missing ()
  "Instala as gramáticas de `my/treesit-languages' que ainda não estão disponíveis."
  (interactive)
  (dolist (lang my/treesit-languages)
    (unless (treesit-language-available-p lang)
      (message "tree-sitter: instalando a gramática %s..." lang)
      (condition-case err
          (if (fboundp 'treesit-ensure-installed)
              (treesit-ensure-installed lang)
            (treesit-install-language-grammar lang))
        (error (message "tree-sitter: falhou em %s: %s" lang (error-message-string err))))))
  (message "tree-sitter: verificação das gramáticas concluída."))

;;;; Servidores via npm
(defconst my/lsp-npm-servers
  '(("astro-ls"                    . "@astrojs/language-server")
    ("typescript-language-server"  . "typescript-language-server")
    ("tsc"                         . "typescript@6")
    ("vscode-json-language-server" . "vscode-langservers-extracted")
    ("tailwindcss-language-server" . "@tailwindcss/language-server")
    ("prettier"                    . "prettier"))
  "Servidores e ferramentas instalados via npm: (EXECUTÁVEL . PACOTE).")

(defun my/lsp-npm-sentinela (proc _evento)
  "Avisa o resultado do processo PROC de instalação via npm."
  (when (memq (process-status proc) '(exit signal))
    (if (zerop (process-exit-status proc))
        (message "lsp: servidores npm instalados.")
      (message "lsp: o npm falhou (código %d); veja *lsp-npm-install*."
               (process-exit-status proc)))))

(defun my/lsp-install-npm-missing ()
  "Instala via npm (em ~/.local) os servidores de `my/lsp-npm-servers' que faltam."
  (interactive)
  (let ((pkgs (cl-loop for (exe . pkg) in my/lsp-npm-servers
                       unless (executable-find exe) collect pkg))
        (npm (executable-find "npm")))
    (cond
     ((null pkgs) nil)
     ((not npm)
      (message "lsp: npm não encontrado; instale o Node (nvm) e use M-x my/lsp-install-missing."))
     (t
      (message "lsp: instalando via npm: %s..." (string-join pkgs ", "))
      (make-process
       :name "lsp-npm-install"
       :buffer (get-buffer-create "*lsp-npm-install*")
       :noquery t
       :command `(,npm "install" "-g" "--prefix" ,(expand-file-name "~/.local") ,@pkgs)
       :sentinel #'my/lsp-npm-sentinela)))))

;;;; rass (rassumfrassum): vários servidores por buffer no Eglot
(defconst my/rass-venv (expand-file-name "~/.local/share/rassumfrassum-venv")
  "Venv Python onde o rass é instalado (evita o bloqueio do pip no Python do sistema).")

(defconst my/rass-presets-dir (expand-file-name "rass-presets/" user-emacs-directory)
  "Presets do rass que acompanham esta config.")

(defun my/python-3.10+ ()
  "Primeiro Python 3.10 ou mais novo encontrado no PATH, ou nil."
  (seq-find
   (lambda (py)
     (and (executable-find py)
          (zerop (call-process py nil nil nil "-c"
                               "import sys; sys.exit(sys.version_info < (3, 10))"))))
   '("python3.13" "python3.12" "python3.11" "python3.10" "python3")))

(defun my/rass-sentinela (proc _evento)
  "Avisa o resultado do processo PROC de instalação do rass."
  (when (memq (process-status proc) '(exit signal))
    (if (zerop (process-exit-status proc))
        (message "rass: instalado.")
      (message "rass: a instalação falhou (código %d); veja *rass-install*."
               (process-exit-status proc)))))

(defun my/rass-install-missing ()
  "Instala o rass (num venv, com um link em ~/.local/bin) se ele ainda não existir."
  (interactive)
  (unless (executable-find "rass")
    (let ((py (my/python-3.10+))
          (bin (expand-file-name "~/.local/bin")))
      (if (not py)
          (message "rass: precisa de Python 3.10+ (macOS: sudo port install python312).")
        (message "rass: instalando...")
        (make-process
         :name "rass-install"
         :buffer (get-buffer-create "*rass-install*")
         :noquery t
         :command
         (list "sh" "-c"
               (format "%s -m venv %s && %s/bin/pip install --quiet rassumfrassum && mkdir -p %s && ln -sf %s/bin/rass %s/rass"
                       (shell-quote-argument py)
                       (shell-quote-argument my/rass-venv)
                       (shell-quote-argument my/rass-venv)
                       (shell-quote-argument bin)
                       (shell-quote-argument my/rass-venv)
                       (shell-quote-argument bin)))
         :sentinel #'my/rass-sentinela)))))

(defun my/arquivos-iguais-p (a b)
  "Não nil se os arquivos A e B têm exatamente o mesmo conteúdo."
  (with-temp-buffer
    (insert-file-contents-literally a)
    (let ((conteudo (buffer-string)))
      (erase-buffer)
      (insert-file-contents-literally b)
      (string= conteudo (buffer-string)))))

(defun my/rass-install-presets ()
  "Copia os presets de `my/rass-presets-dir' para a pasta de configuração do rass."
  (interactive)
  (let ((destino (expand-file-name "rassumfrassum/"
                                   (or (getenv "XDG_CONFIG_HOME") "~/.config"))))
    (when (file-directory-p my/rass-presets-dir)
      (make-directory destino t)
      (dolist (origem (directory-files my/rass-presets-dir t "\\.py\\'"))
        (let ((dst (expand-file-name (file-name-nondirectory origem) destino)))
          (unless (and (file-exists-p dst) (my/arquivos-iguais-p origem dst))
            (copy-file origem dst t)))))))

;;;; Todos os servidores
(defun my/lsp-install-missing ()
  "Instala o que a config usa para LSP e que ainda faltar (npm, rass e presets)."
  (interactive)
  (my/rass-install-presets)
  (my/lsp-install-npm-missing)
  (my/rass-install-missing))

;;;; Agendamento
(defun my/bootstrap-agendar ()
  "Agenda as instalações para quando o Emacs ficar ocioso, depois de abrir."
  (run-with-idle-timer 2 nil #'my/treesit-install-missing)
  (run-with-idle-timer 5 nil #'my/lsp-install-missing))

(unless noninteractive
  (add-hook 'emacs-startup-hook #'my/bootstrap-agendar))

(provide 'init-bootstrap)
;;; init-bootstrap.el ends here
