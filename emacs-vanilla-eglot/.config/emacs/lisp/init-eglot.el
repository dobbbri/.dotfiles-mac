;;; init-eglot.el --- Eglot (LSP embutido) com o rass para vários servidores -*- lexical-binding: t; -*-

;;; Commentary:

;; O Eglot conecta UM servidor por buffer. O Tailwind precisa rodar junto do servidor
;; da linguagem (astro-ls, typescript-language-server...), então esses buffers usam o
;; `rass' (rassumfrassum), um multiplexador que se apresenta ao Eglot como um servidor só
;; e inicia vários por trás. Os "presets" do rass (astrotail, tsxtail, csstail e
;; htmltail) ficam em rass-presets/ e são copiados para ~/.config/rassumfrassum/ pelo
;; init-bootstrap.el. JSON e TypeScript puro usam os servidores padrão do Eglot.

;;; Code:

(use-package astro-ts-mode
  :commands astro-ts-mode)               ; a associação do .astro fica em init-treesit.el

(defun my/eglot-doc-no-k ()
  "Faz o `K' do evil mostrar a documentação (eldoc) neste buffer."
  (setq-local evil-lookup-func #'eldoc-doc-buffer))

(use-package eglot
  :ensure nil
  :hook (((astro-ts-mode js-ts-mode typescript-ts-mode tsx-ts-mode
           json-ts-mode css-ts-mode html-ts-mode)
          . eglot-ensure)
         (eglot-managed-mode . my/eglot-doc-no-k))
  :custom
  (eglot-autoshutdown t)                 ; encerra o servidor ao fechar o último buffer
  (eglot-sync-connect nil)               ; conecta em segundo plano, sem travar a abertura
  (eglot-events-buffer-config '(:size 0 :format full)) ; sem log de eventos (mais rápido)
  ;; Quem formata é o Prettier (Apheleia), nunca o servidor ao digitar.
  (eglot-ignored-server-capabilities '(:documentOnTypeFormattingProvider))
  :config
  ;; O :language-id importa em JS/TSX: sem ele o Eglot deriva o id do nome do modo ("js",
  ;; "tsx") e o typescript-language-server não reconhece o arquivo.
  (dolist (entrada '(((astro-ts-mode :language-id "astro")         . ("rass" "astrotail"))
                     ((tsx-ts-mode :language-id "typescriptreact") . ("rass" "tsxtail"))
                     ((js-ts-mode :language-id "javascript")       . ("rass" "tsxtail"))
                     ((css-ts-mode :language-id "css")             . ("rass" "csstail"))
                     ((html-ts-mode :language-id "html")           . ("rass" "htmltail"))))
    (add-to-list 'eglot-server-programs entrada)))

(provide 'init-eglot)
;;; init-eglot.el ends here
